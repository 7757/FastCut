import AppKit
import Vision

/// On-device multilingual OCR service powered by Apple's native Vision framework.
final class OCRService {
    static let shared = OCRService()
    private let queue = DispatchQueue(label: "com.fastcut.vision.ocr", qos: .userInitiated)

    private init() {}

    /// Asynchronously extract text from an image file on disk.
    /// Calls completion on the main thread with the recognized text ("" if no text was found).
    func recognize(imageURL: URL, completion: @escaping (String) -> Void) {
        queue.async {
            let result = Self.recognizeSync(imageURL: imageURL)
            DispatchQueue.main.async {
                completion(result)
            }
        }
    }

    /// Synchronous Vision OCR pass suitable for background queues.
    static func recognizeSync(imageURL: URL) -> String {
        let request = VNRecognizeTextRequest()
        request.revision = VNRecognizeTextRequestRevision3
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        request.recognitionLanguages = ["zh-Hans", "zh-Hant", "en-US", "ja-JP", "ko-KR"]

        let handler = VNImageRequestHandler(url: imageURL, options: [:])
        do {
            try handler.perform([request])
        } catch {
            NSLog("FastCut OCR error: \(error)")
            return ""
        }

        guard let observations = request.results, !observations.isEmpty else {
            return ""
        }

        struct BoxedText {
            let text: String
            let midY: CGFloat
            let minX: CGFloat
            let height: CGFloat
        }

        let candidates: [BoxedText] = observations.compactMap { obs in
            guard let top = obs.topCandidates(1).first else { return nil }
            let s = top.string.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !s.isEmpty else { return nil }
            let b = obs.boundingBox
            return BoxedText(text: s, midY: b.midY, minX: b.minX, height: max(b.height, 0.01))
        }

        guard !candidates.isEmpty else { return "" }

        // Vision's normalized coordinate space has (0,0) at bottom-left, so higher midY is higher on screen.
        let sortedByY = candidates.sorted { a, b in
            let band = max(min(a.height, b.height) * 0.65, 0.018)
            if abs(a.midY - b.midY) > band {
                return a.midY > b.midY
            }
            return a.minX < b.minX
        }

        // Group tokens lying on the same horizontal visual line.
        var lines: [[BoxedText]] = []
        for item in sortedByY {
            if var lastLine = lines.last, let anchor = lastLine.first {
                let band = max(min(anchor.height, item.height) * 0.65, 0.018)
                if abs(anchor.midY - item.midY) <= band {
                    lastLine.append(item)
                    lines[lines.count - 1] = lastLine
                    continue
                }
            }
            lines.append([item])
        }

        return lines.map { row in
            row.sorted { $0.minX < $1.minX }
                .map(\.text)
                .joined(separator: " ")
        }.joined(separator: "\n")
    }
}
