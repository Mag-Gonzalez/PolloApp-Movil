import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "crav_chicken/endless_record",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      let key = "endless.distance"
      let previous = UserDefaults.standard.integer(forKey: key)
      switch call.method {
      case "read":
        result(previous)
      case "readValleyFragment":
        result(UserDefaults.standard.bool(forKey: "campaign.valleyFragment"))
      case "saveValleyFragment":
        UserDefaults.standard.set(true, forKey: "campaign.valleyFragment")
        result(nil)
      case "saveMax":
        guard let distance = call.arguments as? Int else {
          result(FlutterError(code: "distance", message: "Expected an integer distance", details: nil))
          return
        }
        if distance > previous {
          UserDefaults.standard.set(distance, forKey: key)
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
