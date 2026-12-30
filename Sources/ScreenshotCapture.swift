import AppKit
import CoreGraphics

/// Interactive region/window screenshot capture powered by macOS `/usr/sbin/screencapture`.
final class ScreenshotCapture {
    static let shared = ScreenshotCapture()
    private var isCapturing = false

    private init() {}

    /// Launch the native macOS crosshair capture without polluting the user's clipboard.
    /// Calls `completion(pngData)` on the main queue (`nil` if user cancelled with Esc).
    func captureInteractive(completion: @escaping (Data?) -> Void) {
        guard !isCapturing else { return }
        isCapturing = true

        // Pre-warm local AI worker concurrently while user drags the selection crosshair!
        AITranslator.shared.prewarm()

        // Ensure FastCut is registered in System Settings -> Screen Recording on first use.
        if !CGPreflightScreenCaptureAccess() {
            _ = CGRequestScreenCaptureAccess()
        }

        let tempURL = URL(fileURLWithPath: "/tmp/fastcut-shot-\(UUID().uuidString.prefix(10)).png")
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        // -i: interactive selection (Space toggles window capture), -x: mute camera shutter sound
        proc.arguments = ["-i", "-x", tempURL.path]
        proc.standardInput = FileHandle.nullDevice
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice

        proc.terminationHandler = { [weak self] _ in
            defer { try? FileManager.default.removeItem(at: tempURL) }
            let data: Data?
            if FileManager.default.fileExists(atPath: tempURL.path),
               let raw = try? Data(contentsOf: tempURL),
               !raw.isEmpty {
                data = raw
            } else {
                data = nil
            }
            DispatchQueue.main.async {
                self?.isCapturing = false
                completion(data)
            }
        }

        do {
            try proc.run()
        } catch {
            NSLog("FastCut screencapture failed: \(error)")
            isCapturing = false
            completion(nil)
        }
    }
}
