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
      case "readAudioSettings":
        result(UserDefaults.standard.string(forKey: "campaign.audioSettings"))
      case "writeAudioSettings":
        UserDefaults.standard.set(call.arguments as? String, forKey: "campaign.audioSettings")
        result(nil)
      case "readValleyFragment":
        result(UserDefaults.standard.bool(forKey: "campaign.valleyFragment"))
      case "saveValleyFragment":
        UserDefaults.standard.set(true, forKey: "campaign.valleyFragment")
        result(nil)
      case "readForestFragment":
        result(UserDefaults.standard.bool(forKey: "campaign.forestFragment"))
      case "saveForestFragment":
        UserDefaults.standard.set(true, forKey: "campaign.forestFragment")
        result(nil)
      case "readChapterStats":
        let chapter = call.arguments as? Int ?? 0
        result(UserDefaults.standard.string(forKey: "campaign.chapterStats.\(chapter)"))
      case "saveChapterStats":
        if let args = call.arguments as? [String: Any],
           let chapter = args["chapter"] as? Int,
           let stats = args["stats"] as? String {
          let key = "campaign.chapterStats.\(chapter)"
          if UserDefaults.standard.string(forKey: key) == nil {
            UserDefaults.standard.set(stats, forKey: key)
          }
        }
        result(nil)
      case "resetCampaign":
        for chapter in 1...3 {
          UserDefaults.standard.removeObject(forKey: "campaign.chapterStats.\(chapter)")
        }
        UserDefaults.standard.removeObject(forKey: "campaign.valleyFragment")
        UserDefaults.standard.removeObject(forKey: "campaign.forestFragment")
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
