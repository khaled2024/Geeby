import AppIntents
import Flutter
import UIKit
import Vision

// MARK: - Persistent Local Ingestion Queue (iOS)

final class GeebyIosIngestionQueue: NSObject, FlutterStreamHandler {
  static let shared = GeebyIosIngestionQueue()

  private let storageKey = "geeby_ios_pending_messages"
  private let lock = NSLock()
  private var eventSink: FlutterEventSink?

  private override init() {
    super.init()
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    lock.lock()
    eventSink = events
    lock.unlock()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    lock.lock()
    eventSink = nil
    lock.unlock()
    return nil
  }

  func enqueue(text: String, title: String = "iOS Shortcuts", packageName: String = "ios.shortcuts") {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }

    let payload: [String: Any] = [
      "packageName": packageName,
      "title": title,
      "text": trimmed,
      "timestampMs": Int(Date().timeIntervalSince1970 * 1000),
    ]

    lock.lock()
    let activeSink = eventSink
    lock.unlock()

    if let sink = activeSink {
      DispatchQueue.main.async {
        sink(payload)
      }
      return
    }

    // App is backgrounded or closed: persist locally until Flutter drains it.
    lock.lock()
    var current = UserDefaults.standard.array(forKey: storageKey) as? [[String: Any]] ?? []
    current.append(payload)
    UserDefaults.standard.set(current, forKey: storageKey)
    lock.unlock()
  }

  func drainAll() -> [[String: Any]] {
    lock.lock()
    let items = UserDefaults.standard.array(forKey: storageKey) as? [[String: Any]] ?? []
    if !items.isEmpty {
      UserDefaults.standard.removeObject(forKey: storageKey)
    }
    lock.unlock()
    return items
  }

  @discardableResult
  func handleIncomingUrl(_ url: URL) -> Bool {
    guard url.scheme?.lowercased() == "geeby" else { return false }
    guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
      return false
    }
    let queryItems = components.queryItems ?? []
    let text = queryItems.first(where: { $0.name == "text" })?.value ?? ""
    let sender = queryItems.first(where: { $0.name == "sender" })?.value ?? "iOS Shortcuts"

    if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      enqueue(text: text, title: sender, packageName: "ios.url_scheme")
      return true
    }
    return false
  }
}

// MARK: - Apple Shortcuts AppIntent (iOS 16+)

@available(iOS 16.0, *)
struct LogTransactionIntent: AppIntent {
  static var title: LocalizedStringResource = "تسجيل معاملة في جيبي"
  static var description = IntentDescription(
    "يستقبل نص رسالة البنك أو InstaPay ويسجل المعاملة تلقائياً في تطبيق جيبي في الخلفية."
  )
  static var openAppWhenRun: Bool = false

  @Parameter(title: "نص الرسالة")
  var messageText: String

  @Parameter(title: "المرسل (اختياري)")
  var sender: String?

  func perform() async throws -> some IntentResult & ProvidesDialog {
    GeebyIosIngestionQueue.shared.enqueue(
      text: messageText,
      title: sender ?? "iOS Shortcuts",
      packageName: "ios.shortcuts"
    )
    return .result(dialog: "تم حفظ المعاملة في جيبي بنجاح")
  }
}

@available(iOS 16.0, *)
struct GeebyAppShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: LogTransactionIntent(),
      phrases: [
        "سجل معاملة في \(.applicationName)",
        "Log transaction in \(.applicationName)",
      ],
      shortTitle: "تسجيل معاملة",
      systemImageName: "wallet.pass.fill"
    )
  }
}

// MARK: - AppDelegate

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if GeebyIosIngestionQueue.shared.handleIncomingUrl(url) {
      return true
    }
    return super.application(app, open: url, options: options)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    let methodChannel = FlutterMethodChannel(
      name: "com.geeby/ingestion",
      binaryMessenger: messenger
    )
    methodChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "drainPendingNotifications":
        result(GeebyIosIngestionQueue.shared.drainAll())
      case "isNotificationAccessGranted":
        result(true)
      case "isBatteryOptimizationIgnored":
        result(true)
      case "recognizeReceiptText":
        guard
          let args = call.arguments as? [String: Any],
          let imagePath = args["path"] as? String
        else {
          result(nil)
          return
        }
        Self.recognizeTextFromImage(at: imagePath, completion: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let eventChannel = FlutterEventChannel(
      name: "com.geeby/ingestion_stream",
      binaryMessenger: messenger
    )
    eventChannel.setStreamHandler(GeebyIosIngestionQueue.shared)
  }

  /// On-device Apple Vision OCR (Arabic + English) for InstaPay & Bank receipts.
  private static func recognizeTextFromImage(at path: String, completion: @escaping FlutterResult) {
    DispatchQueue.global(qos: .userInitiated).async {
      guard let image = UIImage(contentsOfFile: path), let cgImage = image.cgImage else {
        DispatchQueue.main.async { completion(nil) }
        return
      }

      let request = VNRecognizeTextRequest { req, error in
        if error != nil {
          DispatchQueue.main.async { completion(nil) }
          return
        }
        let observations = req.results as? [VNRecognizedTextObservation] ?? []
        let lines = observations.compactMap { $0.topCandidates(1).first?.string }
        let fullText = lines.joined(separator: "\n")
        DispatchQueue.main.async { completion(fullText) }
      }
      request.recognitionLevel = .accurate
      request.usesLanguageCorrection = true
      if #available(iOS 16.0, *) {
        request.recognitionLanguages = ["ar-SA", "en-US"]
      }

      let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
      do {
        try handler.perform([request])
      } catch {
        DispatchQueue.main.async { completion(nil) }
      }
    }
  }
}
