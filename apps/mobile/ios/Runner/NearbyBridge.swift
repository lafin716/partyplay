import Flutter
import Foundation
import NearbyConnections

/// iOS side of the `app.partyplay/nearby` platform channel.
///
/// Contract: docs/architecture/NEARBY_CHANNEL.md. All state is touched only on the main
/// thread (method calls arrive on the platform thread; NearbyConnections delegates are
/// configured with the `.main` queue).
///
/// Security: the verification code (`authToken`) and payload bytes are never logged.
final class NearbyBridge: NSObject {
  private static let methodChannelName = "app.partyplay/nearby"
  private static let eventChannelName = "app.partyplay/nearby/events"
  private static let serviceID = "app.partyplay.partyplay"

  private let connectionManager: ConnectionManager
  private let advertiser: Advertiser
  private let discoverer: Discoverer

  private var methodChannel: FlutterMethodChannel?
  private var eventChannel: FlutterEventChannel?

  private var eventSink: FlutterEventSink?

  /// endpointID -> verification handler, held until Dart accepts or rejects.
  private var pendingVerifications: [String: (Bool) -> Void] = [:]
  /// endpointID -> endpoint info string, captured at discovery / connection request time.
  private var endpointInfos: [String: String] = [:]
  /// endpointIDs that reached us through the advertiser (host side).
  private var incomingEndpoints: Set<String> = []
  private var connectedEndpoints: Set<String> = []

  private var isAdvertising = false
  private var isDiscovering = false

  private init(messenger: FlutterBinaryMessenger) {
    connectionManager = ConnectionManager(
      serviceID: NearbyBridge.serviceID, strategy: .star, queue: .main)
    advertiser = Advertiser(connectionManager: connectionManager)
    discoverer = Discoverer(connectionManager: connectionManager)
    super.init()

    connectionManager.delegate = self
    advertiser.delegate = self
    discoverer.delegate = self

    let methodChannel = FlutterMethodChannel(
      name: NearbyBridge.methodChannelName, binaryMessenger: messenger)
    methodChannel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }

    let eventChannel = FlutterEventChannel(
      name: NearbyBridge.eventChannelName, binaryMessenger: messenger)
    eventChannel.setStreamHandler(self)

    // Keep channels alive for the lifetime of the bridge.
    self.methodChannel = methodChannel
    self.eventChannel = eventChannel
  }

  /// Creates the bridge and wires both channels. The caller must retain the returned object
  /// (AppDelegate does).
  static func register(with messenger: FlutterBinaryMessenger) -> NearbyBridge {
    return NearbyBridge(messenger: messenger)
  }

  // MARK: - Method channel

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]

    switch call.method {
    case "ensurePermissions":
      // iOS prompts on first use (Local Network / Bluetooth); nothing to request here.
      result(true)

    case "isAvailable":
      result(true)

    case "startAdvertising":
      guard let endpointInfo = args?["endpointInfo"] as? String else {
        result(badArguments("endpointInfo"))
        return
      }
      if isAdvertising {
        result(FlutterError(code: "ALREADY_ADVERTISING", message: nil, details: nil))
        return
      }
      advertiser.startAdvertising(using: Data(endpointInfo.utf8)) { [weak self] error in
        DispatchQueue.main.async {
          if let error = error {
            result(failed(error))
            return
          }
          self?.isAdvertising = true
          result(nil)
        }
      }

    case "stopAdvertising":
      stopAdvertisingInternal(result: result)

    case "startDiscovery":
      if isDiscovering {
        result(FlutterError(code: "ALREADY_DISCOVERING", message: nil, details: nil))
        return
      }
      discoverer.startDiscovery { [weak self] error in
        DispatchQueue.main.async {
          if let error = error {
            result(failed(error))
            return
          }
          self?.isDiscovering = true
          result(nil)
        }
      }

    case "stopDiscovery":
      stopDiscoveryInternal(result: result)

    case "requestConnection":
      guard
        let endpointID = args?["endpointId"] as? String,
        let endpointInfo = args?["endpointInfo"] as? String
      else {
        result(badArguments("endpointId/endpointInfo"))
        return
      }
      discoverer.requestConnection(to: endpointID, using: Data(endpointInfo.utf8)) { error in
        DispatchQueue.main.async {
          if let error = error {
            result(failed(error))
          } else {
            result(nil)
          }
        }
      }

    case "acceptConnection":
      guard let endpointID = args?["endpointId"] as? String else {
        result(badArguments("endpointId"))
        return
      }
      resolveVerification(endpointID: endpointID, accept: true, result: result)

    case "rejectConnection":
      guard let endpointID = args?["endpointId"] as? String else {
        result(badArguments("endpointId"))
        return
      }
      resolveVerification(endpointID: endpointID, accept: false, result: result)

    case "sendBytes":
      guard
        let endpointID = args?["endpointId"] as? String,
        let typed = args?["bytes"] as? FlutterStandardTypedData
      else {
        result(badArguments("endpointId/bytes"))
        return
      }
      guard connectedEndpoints.contains(endpointID) else {
        result(FlutterError(code: "NOT_CONNECTED", message: nil, details: nil))
        return
      }
      _ = connectionManager.send(typed.data, to: [endpointID]) { error in
        DispatchQueue.main.async {
          if let error = error {
            result(failed(error))
          } else {
            result(nil)
          }
        }
      }

    case "disconnect":
      guard let endpointID = args?["endpointId"] as? String else {
        result(badArguments("endpointId"))
        return
      }
      connectionManager.disconnect(from: endpointID) { error in
        DispatchQueue.main.async {
          if let error = error {
            result(failed(error))
          } else {
            result(nil)
          }
        }
      }

    case "stopAll":
      stopAll(result: result)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func stopAdvertisingInternal(result: FlutterResult?) {
    advertiser.stopAdvertising { [weak self] error in
      DispatchQueue.main.async {
        self?.isAdvertising = false
        if let error = error {
          result?(failed(error))
        } else {
          result?(nil)
        }
      }
    }
  }

  private func stopDiscoveryInternal(result: FlutterResult?) {
    discoverer.stopDiscovery { [weak self] error in
      DispatchQueue.main.async {
        self?.isDiscovering = false
        if let error = error {
          result?(failed(error))
        } else {
          result?(nil)
        }
      }
    }
  }

  private func stopAll(result: @escaping FlutterResult) {
    // Reject anything still waiting for a Dart decision.
    for (_, handler) in pendingVerifications {
      handler(false)
    }
    pendingVerifications.removeAll()

    stopAdvertisingInternal(result: nil)
    stopDiscoveryInternal(result: nil)

    for endpointID in connectedEndpoints {
      connectionManager.disconnect(from: endpointID, completionHandler: nil)
    }
    connectedEndpoints.removeAll()
    incomingEndpoints.removeAll()
    endpointInfos.removeAll()
    result(nil)
  }

  private func resolveVerification(
    endpointID: String, accept: Bool, result: @escaping FlutterResult
  ) {
    guard let handler = pendingVerifications.removeValue(forKey: endpointID) else {
      result(FlutterError(code: "NOT_CONNECTED", message: "no pending connection", details: nil))
      return
    }
    handler(accept)
    result(nil)
  }

  // MARK: - Events

  private func emit(_ event: [String: Any]) {
    DispatchQueue.main.async { [weak self] in
      self?.eventSink?(event)
    }
  }

  private func forget(_ endpointID: String) {
    pendingVerifications.removeValue(forKey: endpointID)
    endpointInfos.removeValue(forKey: endpointID)
    incomingEndpoints.remove(endpointID)
    connectedEndpoints.remove(endpointID)
  }
}

// MARK: - FlutterStreamHandler

extension NearbyBridge: FlutterStreamHandler {
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    eventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }
}

// MARK: - Discovery (client side)

extension NearbyBridge: DiscovererDelegate {
  func discoverer(_ discoverer: Discoverer, didFind endpointID: EndpointID, with context: Data) {
    let info = String(data: context, encoding: .utf8) ?? ""
    endpointInfos[endpointID] = info
    emit(["type": "endpointFound", "endpointId": endpointID, "endpointInfo": info])
  }

  func discoverer(_ discoverer: Discoverer, didLose endpointID: EndpointID) {
    // Keep the info while a connection to it is in progress or established.
    if pendingVerifications[endpointID] == nil && !connectedEndpoints.contains(endpointID) {
      endpointInfos.removeValue(forKey: endpointID)
    }
    emit(["type": "endpointLost", "endpointId": endpointID])
  }
}

// MARK: - Advertising (host side)

extension NearbyBridge: AdvertiserDelegate {
  func advertiser(
    _ advertiser: Advertiser, didReceiveConnectionRequestFrom endpointID: EndpointID,
    with context: Data, connectionRequestHandler: @escaping (Bool) -> Void
  ) {
    // Accept natively; the app-level decision happens at connectionInitiated (Dart).
    endpointInfos[endpointID] = String(data: context, encoding: .utf8) ?? ""
    incomingEndpoints.insert(endpointID)
    connectionRequestHandler(true)
  }
}

// MARK: - Connection lifecycle

extension NearbyBridge: ConnectionManagerDelegate {
  func connectionManager(
    _ connectionManager: ConnectionManager, didReceive verificationCode: String,
    from endpointID: EndpointID, verificationHandler: @escaping (Bool) -> Void
  ) {
    // The verification code is the authToken: it is forwarded to Dart but never logged.
    pendingVerifications[endpointID] = verificationHandler
    emit([
      "type": "connectionInitiated",
      "endpointId": endpointID,
      "endpointInfo": endpointInfos[endpointID] ?? "",
      "authToken": verificationCode,
      "incoming": incomingEndpoints.contains(endpointID),
    ])
  }

  func connectionManager(
    _ connectionManager: ConnectionManager, didReceive data: Data, withID payloadID: PayloadID,
    from endpointID: EndpointID
  ) {
    // Payload bytes are never logged.
    emit([
      "type": "payload",
      "endpointId": endpointID,
      "bytes": FlutterStandardTypedData(bytes: data),
    ])
  }

  func connectionManager(
    _ connectionManager: ConnectionManager, didReceive stream: InputStream,
    withID payloadID: PayloadID, from endpointID: EndpointID,
    cancellationToken token: CancellationToken
  ) {
    // Streams are not part of the contract; ignored.
  }

  func connectionManager(
    _ connectionManager: ConnectionManager, didStartReceivingResourceWithID payloadID: PayloadID,
    from endpointID: EndpointID, at localURL: URL, withName name: String,
    cancellationToken token: CancellationToken
  ) {
    // File resources are not part of the contract; ignored.
  }

  func connectionManager(
    _ connectionManager: ConnectionManager, didReceiveTransferUpdate update: TransferUpdate,
    from endpointID: EndpointID, forPayload payloadID: PayloadID
  ) {
    // Transfer progress is not part of the contract; ignored.
  }

  func connectionManager(
    _ connectionManager: ConnectionManager, didChangeTo state: ConnectionState,
    for endpointID: EndpointID
  ) {
    switch state {
    case .connecting:
      break

    case .connected:
      pendingVerifications.removeValue(forKey: endpointID)
      connectedEndpoints.insert(endpointID)
      emit([
        "type": "connectionResult",
        "endpointId": endpointID,
        "success": true,
        "status": "OK",
      ])

    case .rejected:
      forget(endpointID)
      emit([
        "type": "connectionResult",
        "endpointId": endpointID,
        "success": false,
        "status": "REJECTED",
      ])

    case .disconnected:
      let wasConnected = connectedEndpoints.contains(endpointID)
      forget(endpointID)
      if wasConnected {
        emit(["type": "disconnected", "endpointId": endpointID])
      } else {
        emit([
          "type": "connectionResult",
          "endpointId": endpointID,
          "success": false,
          "status": "DISCONNECTED",
        ])
      }
    }
  }
}

// MARK: - Helpers

private func badArguments(_ names: String) -> FlutterError {
  return FlutterError(code: "FAILED", message: "bad arguments: \(names)", details: nil)
}

private func failed(_ error: Error) -> FlutterError {
  return FlutterError(code: "FAILED", message: error.localizedDescription, details: nil)
}
