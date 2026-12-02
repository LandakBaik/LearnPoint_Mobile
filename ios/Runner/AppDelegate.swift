import Flutter
import Photos
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let downloadChannelName = "com.learnpoint.mobile/device_download"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: downloadChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "saveImageToDownloads" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.handleSaveImage(call: call, result: result)
    }
  }

  private func handleSaveImage(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard
      let args = call.arguments as? [String: Any],
      let typedData = args["bytes"] as? FlutterStandardTypedData,
      let image = UIImage(data: typedData.data)
    else {
      result(FlutterError(code: "INVALID_BYTES", message: "Data gambar tidak valid.", details: nil))
      return
    }

    let fileName = (args["fileName"] as? String) ?? "Jadwal_Pelajaran.png"

    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      let allowed = status == .authorized || status == .limited
      guard allowed else {
        DispatchQueue.main.async {
          result(
            FlutterError(
              code: "PERMISSION_DENIED",
              message: "Izin akses Galeri Photos ditolak.",
              details: nil
            )
          )
        }
        return
      }

      PHPhotoLibrary.shared().performChanges({
        PHAssetChangeRequest.creationRequestForAsset(from: image)
      }) { success, error in
        DispatchQueue.main.async {
          if success {
            result([
              "fileName": fileName,
              "locationLabel": "Galeri Photos",
            ])
          } else {
            result(
              FlutterError(
                code: "SAVE_FAILED",
                message: error?.localizedDescription ?? "Gagal menyimpan gambar ke Galeri Photos.",
                details: nil
              )
            )
          }
        }
      }
    }
  }
}
