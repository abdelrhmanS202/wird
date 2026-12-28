import CoreLocation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var compassStreamHandler: CompassStreamHandler?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    // Native CoreLocation heading stream for Qibla Compass parity on iOS
    let handler = CompassStreamHandler()
    self.compassStreamHandler = handler
    let compassChannel = FlutterEventChannel(
      name: "com.wird.app/compass",
      binaryMessenger: messenger
    )
    compassChannel.setStreamHandler(handler)

    // System permissions & timezone bridge on iOS (prevents MissingPluginException)
    let systemChannel = FlutterMethodChannel(
      name: "com.wird.app/system_permissions",
      binaryMessenger: messenger
    )
    systemChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "getDeviceTimezone":
        result(TimeZone.current.identifier)
      case "checkPermissions":
        result([
          "overlay": true,
          "usageStats": true,
          "batteryOptimization": true,
          "exactAlarm": true,
          "accessibility": false,
          "vpn": false,
        ])
      case "checkOverlayPermission",
           "checkUsageStatsPermission",
           "checkBatteryOptimizationIgnored",
           "checkExactAlarmPermission",
           "canScheduleExactAlarms",
           "isSocialGuardRunning":
        // Android-only capabilities; return safe boolean on iOS
        result(true)
      case "stopPrePrayerPreview",
           "stopPrayerAudio",
           "stopAlarm",
           "stopWirdAlarm",
           "stopSocialGuard",
           "stopSocialGuardService",
           "cancelAllPrayerAlarms",
           "cancelPrayerAlarms",
           "cancelWirdAudioAlarm",
           "cancelSleepReminder",
           "cancelSleepWirdAlarm":
        result(true)
      default:
        result(nil)
      }
    }
  }
}

private final class CompassStreamHandler: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let locationManager = CLLocationManager()
  private var eventSink: FlutterEventSink?

  override init() {
    super.init()
    locationManager.delegate = self
    locationManager.headingFilter = 1.0
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    guard CLLocationManager.headingAvailable() else {
      events(FlutterError(code: "UNAVAILABLE", message: "Compass sensor unavailable", details: nil))
      return nil
    }
    let status: CLAuthorizationStatus
    if #available(iOS 14.0, *) {
      status = locationManager.authorizationStatus
    } else {
      status = CLLocationManager.authorizationStatus()
    }
    if status == .notDetermined {
      locationManager.requestWhenInUseAuthorization()
    }
    locationManager.startUpdatingHeading()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    locationManager.stopUpdatingHeading()
    eventSink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    let heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    if heading >= 0 {
      eventSink?(heading)
    }
  }
}
