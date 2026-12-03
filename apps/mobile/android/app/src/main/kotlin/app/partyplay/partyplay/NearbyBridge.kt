package app.partyplay.partyplay

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.common.api.ApiException
import com.google.android.gms.nearby.Nearby
import com.google.android.gms.nearby.connection.AdvertisingOptions
import com.google.android.gms.nearby.connection.ConnectionInfo
import com.google.android.gms.nearby.connection.ConnectionLifecycleCallback
import com.google.android.gms.nearby.connection.ConnectionResolution
import com.google.android.gms.nearby.connection.ConnectionsClient
import com.google.android.gms.nearby.connection.ConnectionsStatusCodes
import com.google.android.gms.nearby.connection.DiscoveredEndpointInfo
import com.google.android.gms.nearby.connection.DiscoveryOptions
import com.google.android.gms.nearby.connection.EndpointDiscoveryCallback
import com.google.android.gms.nearby.connection.Payload
import com.google.android.gms.nearby.connection.PayloadCallback
import com.google.android.gms.nearby.connection.PayloadTransferUpdate
import com.google.android.gms.nearby.connection.Strategy
import com.google.android.gms.tasks.Task
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Android side of the Nearby Connections channel contract
 * (docs/architecture/NEARBY_CHANNEL.md).
 *
 * Security: authToken and payload bytes are never logged. This class has no logging at all.
 * Identity is the Nearby endpointId; Dart decides authorization at connectionInitiated.
 */
class NearbyBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val methodChannel = MethodChannel(messenger, METHOD_CHANNEL)
    private val eventChannel = EventChannel(messenger, EVENT_CHANNEL)
    private val mainHandler = Handler(Looper.getMainLooper())

    // Only touched on the main thread.
    private var eventSink: EventChannel.EventSink? = null
    private val pendingPermissionResults = mutableListOf<MethodChannel.Result>()

    private val connections: ConnectionsClient by lazy {
        Nearby.getConnectionsClient(activity.applicationContext)
    }

    private val connectionLifecycleCallback = object : ConnectionLifecycleCallback() {
        override fun onConnectionInitiated(endpointId: String, info: ConnectionInfo) {
            emit(
                mapOf(
                    "type" to "connectionInitiated",
                    "endpointId" to endpointId,
                    "endpointInfo" to String(info.endpointInfo, Charsets.UTF_8),
                    "authToken" to info.authenticationDigits,
                    "incoming" to info.isIncomingConnection,
                )
            )
        }

        override fun onConnectionResult(endpointId: String, resolution: ConnectionResolution) {
            val status = resolution.status
            emit(
                mapOf(
                    "type" to "connectionResult",
                    "endpointId" to endpointId,
                    "success" to status.isSuccess,
                    "status" to (status.statusMessage ?: "code ${status.statusCode}"),
                )
            )
        }

        override fun onDisconnected(endpointId: String) {
            emit(mapOf("type" to "disconnected", "endpointId" to endpointId))
        }
    }

    private val endpointDiscoveryCallback = object : EndpointDiscoveryCallback() {
        override fun onEndpointFound(endpointId: String, info: DiscoveredEndpointInfo) {
            if (info.serviceId != SERVICE_ID) return
            emit(
                mapOf(
                    "type" to "endpointFound",
                    "endpointId" to endpointId,
                    "endpointInfo" to String(info.endpointInfo, Charsets.UTF_8),
                )
            )
        }

        override fun onEndpointLost(endpointId: String) {
            emit(mapOf("type" to "endpointLost", "endpointId" to endpointId))
        }
    }

    private val payloadCallback = object : PayloadCallback() {
        override fun onPayloadReceived(endpointId: String, payload: Payload) {
            // BYTES only; FILE and STREAM payloads are not part of the protocol.
            if (payload.type != Payload.Type.BYTES) return
            val bytes = payload.asBytes() ?: return
            emit(mapOf("type" to "payload", "endpointId" to endpointId, "bytes" to bytes))
        }

        override fun onPayloadTransferUpdate(endpointId: String, update: PayloadTransferUpdate) {
            // Not forwarded: the contract only exposes complete BYTES payloads.
        }
    }

    /** Registers the method and event channels. Call once per Flutter engine. */
    fun attach() {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
    }

    /** Stops all Nearby activity and detaches the channels. Safe to call more than once. */
    fun dispose() {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        eventSink = null
        pendingPermissionResults.clear()
        if (isNearbyAvailable()) {
            runCatching { stopEverything() }
        }
    }

    /** Stops advertising, discovery and all endpoints (Nearby has no single stop-all call). */
    private fun stopEverything() {
        connections.stopAdvertising()
        connections.stopDiscovery()
        connections.stopAllEndpoints()
    }

    // region EventChannel.StreamHandler

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    // endregion

    // region MethodChannel.MethodCallHandler

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "ensurePermissions" -> ensurePermissions(result)
                "isAvailable" -> result.success(isNearbyAvailable())
                "startAdvertising" -> {
                    requireAvailable()
                    val info = requireString(call, "endpointInfo")
                    connections.startAdvertising(
                        info.toByteArray(Charsets.UTF_8),
                        SERVICE_ID,
                        connectionLifecycleCallback,
                        AdvertisingOptions.Builder().setStrategy(STRATEGY).build(),
                    ).replyWith(result)
                }
                "stopAdvertising" -> {
                    requireAvailable()
                    connections.stopAdvertising()
                    result.success(null)
                }
                "startDiscovery" -> {
                    requireAvailable()
                    connections.startDiscovery(
                        SERVICE_ID,
                        endpointDiscoveryCallback,
                        DiscoveryOptions.Builder().setStrategy(STRATEGY).build(),
                    ).replyWith(result)
                }
                "stopDiscovery" -> {
                    requireAvailable()
                    connections.stopDiscovery()
                    result.success(null)
                }
                "requestConnection" -> {
                    requireAvailable()
                    val endpointId = requireString(call, "endpointId")
                    val info = requireString(call, "endpointInfo")
                    connections.requestConnection(
                        info.toByteArray(Charsets.UTF_8),
                        endpointId,
                        connectionLifecycleCallback,
                    ).replyWith(result)
                }
                "acceptConnection" -> {
                    requireAvailable()
                    val endpointId = requireString(call, "endpointId")
                    connections.acceptConnection(endpointId, payloadCallback).replyWith(result)
                }
                "rejectConnection" -> {
                    requireAvailable()
                    val endpointId = requireString(call, "endpointId")
                    connections.rejectConnection(endpointId).replyWith(result)
                }
                "sendBytes" -> {
                    requireAvailable()
                    val endpointId = requireString(call, "endpointId")
                    val bytes = call.argument<ByteArray>("bytes")
                        ?: throw NativeError(ERROR_FAILED, "missing argument: bytes")
                    connections.sendPayload(endpointId, Payload.fromBytes(bytes))
                        .replyWith(result)
                }
                "disconnect" -> {
                    requireAvailable()
                    val endpointId = requireString(call, "endpointId")
                    connections.disconnectFromEndpoint(endpointId)
                    result.success(null)
                }
                "stopAll" -> {
                    requireAvailable()
                    stopEverything()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: NativeError) {
            result.error(e.code, e.message, null)
        } catch (e: Exception) {
            val (code, message) = mapFailure(e)
            result.error(code, message, null)
        }
    }

    // endregion

    // region Permissions

    private fun ensurePermissions(result: MethodChannel.Result) {
        val missing = requiredPermissions().filter {
            activity.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED
        }
        if (missing.isEmpty()) {
            result.success(true)
            return
        }
        pendingPermissionResults.add(result)
        activity.requestPermissions(missing.toTypedArray(), PERMISSION_REQUEST_CODE)
    }

    /**
     * Called from MainActivity.onRequestPermissionsResult. Resolves every pending
     * ensurePermissions call with whether all required permissions are now granted.
     */
    fun onRequestPermissionsResult(requestCode: Int) {
        if (requestCode != PERMISSION_REQUEST_CODE) return
        val allGranted = requiredPermissions().all {
            activity.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED
        }
        val waiting = pendingPermissionResults.toList()
        pendingPermissionResults.clear()
        waiting.forEach { it.success(allGranted) }
    }

    private fun requiredPermissions(): List<String> {
        val permissions = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            permissions.add(Manifest.permission.BLUETOOTH_SCAN)
            permissions.add(Manifest.permission.BLUETOOTH_ADVERTISE)
            permissions.add(Manifest.permission.BLUETOOTH_CONNECT)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            permissions.add(Manifest.permission.NEARBY_WIFI_DEVICES)
        }
        if (Build.VERSION.SDK_INT <= Build.VERSION_CODES.S_V2) {
            permissions.add(Manifest.permission.ACCESS_FINE_LOCATION)
        }
        if (Build.VERSION.SDK_INT <= Build.VERSION_CODES.R) {
            permissions.add(Manifest.permission.ACCESS_COARSE_LOCATION)
        }
        return permissions
    }

    // endregion

    // region Helpers

    private fun isNearbyAvailable(): Boolean =
        GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(activity) ==
            ConnectionResult.SUCCESS

    private fun requireAvailable() {
        if (!isNearbyAvailable()) {
            throw NativeError(ERROR_UNAVAILABLE, "Google Play services is not available")
        }
    }

    private fun requireString(call: MethodCall, key: String): String =
        call.argument<String>(key) ?: throw NativeError(ERROR_FAILED, "missing argument: $key")

    /** Completes the MethodChannel result from a Nearby Task (success or mapped failure). */
    private fun Task<Void>.replyWith(result: MethodChannel.Result) {
        addOnSuccessListener { result.success(null) }
        addOnFailureListener { e ->
            val (code, message) = mapFailure(e)
            result.error(code, message, null)
        }
    }

    private fun mapFailure(e: Exception): Pair<String, String> {
        val statusCode = (e as? ApiException)?.statusCode
        val code = when (statusCode) {
            ConnectionsStatusCodes.STATUS_ALREADY_ADVERTISING -> ERROR_ALREADY_ADVERTISING
            ConnectionsStatusCodes.STATUS_ALREADY_DISCOVERING -> ERROR_ALREADY_DISCOVERING
            ConnectionsStatusCodes.STATUS_ENDPOINT_UNKNOWN,
            ConnectionsStatusCodes.STATUS_NOT_CONNECTED_TO_ENDPOINT -> ERROR_NOT_CONNECTED
            ConnectionsStatusCodes.MISSING_PERMISSION_BLUETOOTH_SCAN,
            ConnectionsStatusCodes.MISSING_PERMISSION_BLUETOOTH_ADVERTISE,
            ConnectionsStatusCodes.MISSING_PERMISSION_BLUETOOTH_CONNECT,
            ConnectionsStatusCodes.MISSING_PERMISSION_ACCESS_FINE_LOCATION,
            ConnectionsStatusCodes.MISSING_PERMISSION_NEARBY_WIFI_DEVICES,
            ConnectionsStatusCodes.MISSING_PERMISSION_ACCESS_COARSE_LOCATION,
            -> ERROR_PERMISSION_DENIED
            else -> ERROR_FAILED
        }
        val message = e.message ?: "code ${statusCode ?: "unknown"}"
        return code to message
    }

    /** Posts an event to Dart on the main thread. Events are dropped when nobody listens. */
    private fun emit(event: Map<String, Any?>) {
        mainHandler.post { eventSink?.success(event) }
    }

    private class NativeError(val code: String, message: String) : Exception(message)

    // endregion

    companion object {
        const val METHOD_CHANNEL = "app.partyplay/nearby"
        const val EVENT_CHANNEL = "app.partyplay/nearby/events"
        const val SERVICE_ID = "app.partyplay.partyplay"
        private val STRATEGY = Strategy.P2P_STAR
        private const val PERMISSION_REQUEST_CODE = 0x4E42 // "NB"

        const val ERROR_UNAVAILABLE = "UNAVAILABLE"
        const val ERROR_PERMISSION_DENIED = "PERMISSION_DENIED"
        const val ERROR_ALREADY_ADVERTISING = "ALREADY_ADVERTISING"
        const val ERROR_ALREADY_DISCOVERING = "ALREADY_DISCOVERING"
        const val ERROR_NOT_CONNECTED = "NOT_CONNECTED"
        const val ERROR_FAILED = "FAILED"
    }
}
