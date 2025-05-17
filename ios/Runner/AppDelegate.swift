import Flutter
import ActivityKit
import WidgetKit
import UIKit
let UserDefaultsGroup = "group.com.mediasaber.dc"

@main
@available(iOS 16.1, *)
@objc class AppDelegate: FlutterAppDelegate {
	var channal: FlutterMethodChannel?
	var activity: Activity<UpListAttributes>?

	override func application(
		_ application: UIApplication,
		didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
	) -> Bool {
		let controller = window?.rootViewController as! FlutterViewController
		let nativeChannel = FlutterMethodChannel(name: "com.mediasaber.dockerCopilot/native", binaryMessenger: controller.binaryMessenger)
		channal = nativeChannel
		nativeChannel.setMethodCallHandler { (call, result) in
			let params = call.arguments as? Dictionary<String, Any>
			print("method: \(call.method) params: \(String(describing: params))")
			switch call.method {
			case "kReloadToken":
				guard let server = params?["server"] as? String, let token = params?["token"] as? String else {
					return
				}
				self.reloadToken(server: server, token: token)
				result(0)
			case "kUpdateProgress":
				guard let name = params?["name"] as? String, let content = params?["content"] as? String, let progress = params?["progress"] as? Double, let isDone = params?["isDone"] as? Bool else {
					return
				}
				if let activity = self.activity {
					self.updateLiveActivity(content: content, progress: progress, isDone: isDone, name: name)
				} else {
					self.startLiveActivity(content: content, progress: progress, isDone: isDone, name: name)
				}
			case "updateAppIcon":
				guard let args = params as? [String: Any], let iconName = args["iconName"] as? String else {
					result(FlutterError(code: "INVALID_ARGUMENT", message: "Icon name not provided", details: nil))
					return
				}
				
				if #available(iOS 10.3, *) {
					let alternateIconName: String? = iconName == "AppIcon" ? nil : iconName
					
					UIApplication.shared.setAlternateIconName(alternateIconName) { (error) in
						if let error = error {
							result(FlutterError(code: "ICON_UPDATE_ERROR", message: error.localizedDescription, details: nil))
						} else {
							result(true)
						}
					}
				} else {
					result(FlutterError(code: "NOT_SUPPORTED", message: "Alternate icons not supported on this iOS version", details: nil))
				}
			default:
				result(FlutterMethodNotImplemented)
			}
		}
		GeneratedPluginRegistrant.register(with: self)
		return super.application(application, didFinishLaunchingWithOptions: launchOptions)
	}

	override func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
		print("application URL:\(url)")
		channal?.invokeMethod("route", arguments: [
			"path": url.absoluteString
		])
		return true
	}


	func reloadToken(server: String, token: String) {
		let userDefaults = UserDefaults(suiteName: UserDefaultsGroup)
		userDefaults?.set(server, forKey: "server")
		userDefaults?.set(token, forKey: "token")
		refreshWidget()
	}

	func refreshWidget() {
		WidgetCenter.shared.reloadTimelines(ofKind: "com.dc.update")
		print("Widget refreshed!")
	}


	func startLiveActivity(content: String, progress: Double, isDone: Bool, name: String) {
		let attributes = UpListAttributes(name: "更新进度")
		let initialState = UpListAttributes.ContentState(content: content, progress: progress, isDone: isDone, name: name)
		do {
			let activity = try Activity<UpListAttributes>.request(
				attributes: attributes,
				contentState: initialState,
				pushType: nil
			)
			print("Live Activity started: \(activity.id)")
			self.activity = activity
		} catch {
			print("Error starting Live Activity: \(error)")
		}
	}

	func updateLiveActivity(content: String, progress: Double, isDone: Bool, name: String) {
		if isDone || progress == 100 {
			endLiveActivity(content: content, progress: progress, isDone: isDone, name: name)
		} else {
			Task {
				let state = UpListAttributes.ContentState(content: content, progress: progress, isDone: isDone, name: name)
				await self.activity?.update(using: state)
			}
		}
	}

	func endLiveActivity(content: String = "", progress: Double = 100, isDone: Bool = true, name: String) {
		let finalState = UpListAttributes.ContentState(content: content, progress: progress, isDone: isDone, name: name)
		Task {
			await self.activity?.end(using: finalState, dismissalPolicy: .after(.now + 5))
			self.activity = nil
		}
	}

	
}

