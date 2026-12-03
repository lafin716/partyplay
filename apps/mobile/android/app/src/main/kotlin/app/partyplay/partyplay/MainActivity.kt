package app.partyplay.partyplay

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity: FlutterActivity() {
    private var nearbyBridge: NearbyBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        nearbyBridge?.dispose()
        nearbyBridge = NearbyBridge(this, flutterEngine.dartExecutor.binaryMessenger).also {
            it.attach()
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        nearbyBridge?.dispose()
        nearbyBridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        nearbyBridge?.onRequestPermissionsResult(requestCode)
    }

    override fun onDestroy() {
        nearbyBridge?.dispose()
        nearbyBridge = null
        super.onDestroy()
    }
}
