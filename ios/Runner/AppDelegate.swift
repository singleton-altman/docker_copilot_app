import Flutter
import ActivityKit
import WidgetKit
import UIKit
import Bugly
let UserDefaultsGroup = "group.com.dongs.dockercopilot"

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
			let params = call.arguments as? [String: Any]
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
				if self.activity != nil {
					self.updateLiveActivity(content: content, progress: progress, isDone: isDone, name: name)
				} else {
					self.startLiveActivity(content: content, progress: progress, isDone: isDone, name: name)
				}
			case "updateAppIcon":
				guard let args = params as? [String: Any], let iconName = args["iconName"] as? String else {
					result(FlutterError(code: "INVALID_ARGUMENT", message: "Icon name not provided", details: nil))
					return
				}
				
				// 移除了不必要的iOS版本检查，因为类已经声明了@available(iOS 16.1, *)
				let alternateIconName: String? = iconName == "AppIcon" ? nil : iconName
				
				UIApplication.shared.setAlternateIconName(alternateIconName) { (error) in
					if let error = error {
						result(FlutterError(code: "ICON_UPDATE_ERROR", message: error.localizedDescription, details: nil))
					} else {
						result(true)
					}
				}
			case "kUpdateWidgetSnapshot":
				guard
					let args = params,
					let data = try? JSONSerialization.data(withJSONObject: args),
					let json = String(data: data, encoding: .utf8)
				else {
					result(FlutterError(
						code: "INVALID_ARGUMENT",
						message: "Invalid widget snapshot",
						details: nil
					))
					return
				}
				UserDefaults(suiteName: UserDefaultsGroup)?
					.set(json, forKey: "widgetSnapshotJSON")
				WidgetCenter.shared.reloadTimelines(ofKind: "DockerCopilotWidget")
				result(0)
			case "kInitCrashReporting":
				self.enableCrashReporting()
				result(0)
			case "kReportCrash":
				let message = params?["message"] as? String ?? "Dart crash"
				let stack = params?["stack"] as? String ?? ""
				self.reportCrash(message: message, stack: stack)
				result(0)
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
		WidgetCenter.shared.reloadTimelines(ofKind: "DockerCopilotWidget")
		print("Widget refreshed!")
	}

	#if targetEnvironment(simulator)
	private func enableCrashReporting() {}
	private func reportCrash(message: String, stack: String) {}
	#else
	private var buglyStarted = false

	private func enableCrashReporting() {
		guard !buglyStarted,
			let info = Bundle.main.infoDictionary,
			let appId = info["BuglyAppID"] as? String,
			!appId.isEmpty
		else {
			return
		}
		let config = BuglyConfig()
		config.version = Bundle.main.object(
			forInfoDictionaryKey: "CFBundleShortVersionString"
		) as? String
		config.channel = Bundle.main.bundleIdentifier
		config.consolelogEnable = false
		config.unexpectedTerminatingDetectionEnable = true
		config.reportLogLevel = .error
		#if DEBUG
		config.debugMode = true
		let developmentDevice = true
		#else
		config.debugMode = false
		let developmentDevice = false
		#endif
		Bugly.start(
			withAppId: appId,
			developmentDevice: developmentDevice,
			config: config
		)
		if let appKey = info["BuglyAppKey"] as? String, !appKey.isEmpty {
			Bugly.setUserValue(appKey, forKey: "bugly_app_key")
		}
		buglyStarted = true
	}

	private func reportCrash(message: String, stack: String) {
		guard buglyStarted else { return }
		let exception = NSException(
			name: NSExceptionName("DartException"),
			reason: "\(message)\n\(stack)",
			userInfo: nil
		)
		Bugly.reportException(exception)
	}
	#endif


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
