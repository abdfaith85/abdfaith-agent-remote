// Abdfaith Agent Remote — iOS entry point.
//
// Original code for this project. Standard Flutter embedding: the Dart
// app in lib/main.dart runs inside this FlutterAppDelegate. No keys, no
// telemetry, no third-party SDKs are initialised here.
//
// NOTE (iOS notifications): lib/services/notifications.dart currently
// initialises flutter_local_notifications for Android only and requests
// the notification permission on Android only. On iOS the plugin needs
// DarwinInitializationSettings and a requestPermissions() call before
// agentFinished() can show anything — see mobile/NOTES.md. That is a
// Dart-side change for a later step; no native code is needed for it.
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
