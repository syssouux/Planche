import Flutter
import UIKit
import UnrarKit

/// Extraction CBR/RAR avec UnrarKit, hors du thread principal.
public class CbrPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "app.vignettes/cbr", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(CbrPlugin(), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "extract" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard let args = call.arguments as? [String: Any],
          let archivePath = args["archive"] as? String,
          let dest = args["dest"] as? String else {
      result(FlutterError(code: "args", message: "Arguments manquants", details: nil))
      return
    }
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        try FileManager.default.createDirectory(atPath: dest, withIntermediateDirectories: true, attributes: nil)
        let archive = try URKArchive(path: archivePath)
        try archive.extractFiles(to: dest, overwrite: true)
        DispatchQueue.main.async { result(nil) }
      } catch {
        let message = error.localizedDescription
        DispatchQueue.main.async { result(FlutterError(code: "rar", message: message, details: nil)) }
      }
    }
  }
}
