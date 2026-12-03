import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  /// Retained for the app lifetime; owns the `app.partyplay/nearby` channels.
  private var nearbyBridge: NearbyBridge?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let messenger = self.registrar(forPlugin: "NearbyBridge")?.messenger() {
      nearbyBridge = NearbyBridge.register(with: messenger)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
