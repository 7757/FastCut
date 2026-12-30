import AppKit
import CryptoKit
import ImageIO
import SwiftUI

enum ClipKind: String, Codable {
    case text
    case image
    case file
}

struct CopyMetadata {
    var sourceAppBundleID: String?
    var sourceAppName: String?
}

struct ClipItem: Codable, Identifiable, Equatable {
    let id: UUID
    var kind: ClipKind
    var text: String?
    var imageFile: String?          // filename inside images/
    var contentHash: String
    var date: Date

    // v2.0 payloads & pinning
    var filePaths: [String]?
    var rtfFile: String?            // optional rich-text sidecar inside rich/
    var isPinned: Bool
    var pinnedAt: Date?

    // v2.0 copy-time metadata
    var sourceAppBundleID: String?
    var sourceAppName: String?
    var charCount: Int?
    var wordCount: Int?
    var lineCount: Int?
    var imageWidth: Int?
    var imageHeight: Int?
    var byteSize: Int?

    // v2.0 persistent Vision OCR & AI Translation cache
    // nil = OCR not run yet; "" = OCR ran and found 0 text
    var ocrText: String?
    var translatedText: String?
    var translatedLang: String?
    var translatedProvider: String?

    init(
        id: UUID = UUID(),
        kind: ClipKind,
        text: String? = nil,
        imageFile: String? = nil,
        contentHash: String,
        date: Date = Date(),
        filePaths: [String]? = nil,
        rtfFile: String? = nil,
        isPinned: Bool = false,
        pinnedAt: Date? = nil,
        sourceAppBundleID: String? = nil,
        sourceAppName: String? = nil,
        charCount: Int? = nil,
        wordCount: Int? = nil,
        lineCount: Int? = nil,
        imageWidth: Int? = nil,
        imageHeight: Int? = nil,
        byteSize: Int? = nil,
        ocrText: String? = nil,
        translatedText: String? = nil,
        translatedLang: String? = nil,
        translatedProvider: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.imageFile = imageFile
        self.contentHash = contentHash
        self.date = date
        self.filePaths = filePaths
        self.rtfFile = rtfFile
        self.isPinned = isPinned
        self.pinnedAt = pinnedAt
        self.sourceAppBundleID = sourceAppBundleID
        self.sourceAppName = sourceAppName
        self.charCount = charCount
        self.wordCount = wordCount
        self.lineCount = lineCount
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.byteSize = byteSize
        self.ocrText = ocrText
        self.translatedText = translatedText
        self.translatedLang = translatedLang
        self.translatedProvider = translatedProvider
    }

    enum CodingKeys: String, CodingKey {
        case id, kind, text, imageFile, contentHash, date
        case filePaths, rtfFile, isPinned, pinnedAt
        case sourceAppBundleID, sourceAppName
        case charCount, wordCount, lineCount, imageWidth, imageHeight, byteSize
        case ocrText, translatedText, translatedLang, translatedProvider
    }

    /// Backward-compatible decoder: seamlessly migrates v1.0.x history.json records.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        self.kind = try c.decode(ClipKind.self, forKey: .kind)
        self.text = try c.decodeIfPresent(String.self, forKey: .text)
        self.imageFile = try c.decodeIfPresent(String.self, forKey: .imageFile)
        self.contentHash = try c.decode(String.self, forKey: .contentHash)
        self.date = (try? c.decode(Date.self, forKey: .date)) ?? Date()

        self.filePaths = try c.decodeIfPresent([String].self, forKey: .filePaths)
        self.rtfFile = try c.decodeIfPresent(String.self, forKey: .rtfFile)
        self.isPinned = try c.decodeIfPresent(Bool.self, forKey: .isPinned) ?? false
        self.pinnedAt = try c.decodeIfPresent(Date.self, forKey: .pinnedAt)

        self.sourceAppBundleID = try c.decodeIfPresent(String.self, forKey: .sourceAppBundleID)
        self.sourceAppName = try c.decodeIfPresent(String.self, forKey: .sourceAppName)
        self.charCount = try c.decodeIfPresent(Int.self, forKey: .charCount)
        self.wordCount = try c.decodeIfPresent(Int.self, forKey: .wordCount)
        self.lineCount = try c.decodeIfPresent(Int.self, forKey: .lineCount)
        self.imageWidth = try c.decodeIfPresent(Int.self, forKey: .imageWidth)
        self.imageHeight = try c.decodeIfPresent(Int.self, forKey: .imageHeight)
        self.byteSize = try c.decodeIfPresent(Int.self, forKey: .byteSize)

        self.ocrText = try c.decodeIfPresent(String.self, forKey: .ocrText)
        self.translatedText = try c.decodeIfPresent(String.self, forKey: .translatedText)
        self.translatedLang = try c.decodeIfPresent(String.self, forKey: .translatedLang)
        self.translatedProvider = try c.decodeIfPresent(String.self, forKey: .translatedProvider)
    }
}

/// Lossy element wrapper so a single corrupted JSON entry never invalidates the whole history array.
private struct LossyElement<T: Decodable>: Decodable {
    let value: T?
    init(from decoder: Decoder) throws {
        self.value = try? T(from: decoder)
    }
}

func sha256Hex(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}

// MARK: - Content Classification & Color Conversion

enum ClipContent {
    case url
    case email
    case filePath
    case color(NSColor)
    case number
    case code
    case multiline
    case text

    static func classify(_ raw: String) -> ClipContent {
        let slice = raw.count > 4096 ? String(raw.prefix(4096)) : raw
        let s = slice.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return .text }
        let lower = s.lowercased()
        if !s.contains("\n") && !s.contains(" ") {
            if lower.hasPrefix("http://") || lower.hasPrefix("https://") || lower.hasPrefix("www.") {
                return .url
            }
            if isEmail(s) { return .email }
        }
        if !s.contains("\n"), (s.hasPrefix("/") || s.hasPrefix("~/") || lower.hasPrefix("file://")) {
            return .filePath
        }
        if let c = parseColor(s) { return .color(c) }
        if isNumberLike(s) { return .number }
        if looksLikeCode(s) { return .code }
        if s.contains("\n") { return .multiline }
        return .text
    }

    var symbol: String {
        switch self {
        case .url:       return "link"
        case .email:     return "envelope.fill"
        case .filePath:  return "folder.fill"
        case .color:     return "paintpalette.fill"
        case .number:    return "number"
        case .code:      return "chevron.left.forwardslash.chevron.right"
        case .multiline: return "text.alignleft"
        case .text:      return "text.quote"
        }
    }

    var tint: Color {
        switch self {
        case .url:       return .blue
        case .email:     return .teal
        case .filePath:  return .indigo
        case .color:     return .pink
        case .number:    return .orange
        case .code:      return .purple
        case .multiline: return .gray
        case .text:      return .secondary
        }
    }

    var label: String? {
        switch self {
        case .url:      return L10n.tr("Link", "链接", "リンク", "링크")
        case .email:    return L10n.tr("Email", "邮箱", "メール", "이메일")
        case .filePath: return L10n.tr("File path", "文件路径", "ファイルパス", "파일 경로")
        case .color:    return L10n.tr("Color", "颜色", "カラー", "색상")
        case .number:   return L10n.tr("Number", "数字", "数値", "숫자")
        case .code:     return L10n.tr("Code", "代码", "コード", "코드")
        default:        return nil
        }
    }

    var isCodeOrMultiline: Bool {
        switch self {
        case .code, .multiline: return true
        default: return false
        }
    }

    // MARK: Color Formatting

    static func colorFormats(_ color: NSColor) -> (hex: String, rgb: String, hsl: String) {
        let c = color.usingColorSpace(.sRGB) ?? color
        let r = max(0, min(1, c.redComponent))
        let g = max(0, min(1, c.greenComponent))
        let b = max(0, min(1, c.blueComponent))
        let ri = Int(round(r * 255))
        let gi = Int(round(g * 255))
        let bi = Int(round(b * 255))
        let hex = String(format: "#%02X%02X%02X", ri, gi, bi)
        let rgb = "rgb(\(ri), \(gi), \(bi))"

        let maxC = max(r, g, b)
        let minC = min(r, g, b)
        let l = (maxC + minC) / 2
        var h: CGFloat = 0
        var s: CGFloat = 0
        let d = maxC - minC
        if d > 0.0001 {
            s = l > 0.5 ? d / (2 - maxC - minC) : d / (maxC + minC)
            if maxC == r {
                h = (g - b) / d + (g < b ? 6 : 0)
            } else if maxC == g {
                h = (b - r) / d + 2
            } else {
                h = (r - g) / d + 4
            }
            h /= 6
        }
        let hsl = "hsl(\(Int(round(h * 360))), \(Int(round(s * 100)))%, \(Int(round(l * 100)))%)"
        return (hex, rgb, hsl)
    }

    // MARK: Detectors

    private static func isEmail(_ s: String) -> Bool {
        guard !s.contains(" "), !s.contains("\n") else { return false }
        let parts = s.split(separator: "@")
        return parts.count == 2 && !parts[0].isEmpty && parts[1].contains(".")
    }

    private static func isNumberLike(_ s: String) -> Bool {
        guard !s.isEmpty, s.count <= 40, !s.contains("\n") else { return false }
        let allowed = CharacterSet(charactersIn: "0123456789 ,.-+()$¥€£%")
        return s.contains(where: { $0.isNumber })
            && s.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    private static func looksLikeCode(_ s: String) -> Bool {
        guard s.contains("\n") || s.contains("{") || s.contains("=>") else { return false }
        let markers = ["func ", "let ", "const ", "import ", "def ", "class ", "struct ",
                       "return ", "SELECT ", "export ", "public ", "private ", "->", "=>", "{\n"]
        var hits = 0
        for m in markers where s.contains(m) {
            hits += 1
            if hits >= 2 { return true }
        }
        if (s.hasPrefix("{") && s.hasSuffix("}")) || (s.hasPrefix("[") && s.hasSuffix("]")) {
            return s.contains(":") || s.contains("\n")
        }
        return false
    }

    static func parseColor(_ s: String) -> NSColor? {
        guard s.count <= 42, !s.contains("\n") else { return nil }
        if s.hasPrefix("#") {
            var h = String(s.dropFirst())
            guard (h.count == 3 || h.count == 6 || h.count == 8), h.allSatisfy(\.isHexDigit) else { return nil }
            if h.count == 3 { h = h.map { "\($0)\($0)" }.joined() }
            var v: UInt64 = 0
            Scanner(string: h).scanHexInt64(&v)
            if h.count == 8 {
                return NSColor(
                    srgbRed: CGFloat((v >> 24) & 0xff) / 255,
                    green: CGFloat((v >> 16) & 0xff) / 255,
                    blue: CGFloat((v >> 8) & 0xff) / 255,
                    alpha: CGFloat(v & 0xff) / 255
                )
            }
            return NSColor(
                srgbRed: CGFloat((v >> 16) & 0xff) / 255,
                green: CGFloat((v >> 8) & 0xff) / 255,
                blue: CGFloat(v & 0xff) / 255,
                alpha: 1
            )
        }
        let lower = s.lowercased()
        if lower.hasPrefix("rgb(") && lower.hasSuffix(")") {
            let body = lower.dropFirst(4).dropLast()
            let nums = body.split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
            guard nums.count == 3, nums.allSatisfy({ (0...255).contains($0) }) else { return nil }
            return NSColor(srgbRed: nums[0] / 255, green: nums[1] / 255, blue: nums[2] / 255, alpha: 1)
        }
        return nil
    }
}

// MARK: - App & File Icon Cache

final class IconCache {
    static let shared = IconCache()
    private let appCache = NSCache<NSString, NSImage>()
    private let fileCache = NSCache<NSString, NSImage>()

    private init() {
        appCache.countLimit = 128
        fileCache.countLimit = 256
    }

    func appIcon(bundleID: String?) -> NSImage? {
        guard let id = bundleID, !id.isEmpty else { return nil }
        if id == "com.apple.UniversalClipboard" {
            return NSImage(systemSymbolName: "iphone.and.arrow.forward", accessibilityDescription: "Universal Clipboard")
        }
        if id == "com.fastcut.screenshot" {
            return NSImage(systemSymbolName: "viewfinder", accessibilityDescription: "Screenshot")
        }
        let key = id as NSString
        if let cached = appCache.object(forKey: key) { return cached }
        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return nil }
        let icon = NSWorkspace.shared.icon(forFile: appURL.path)
        icon.size = NSSize(width: 18, height: 18)
        appCache.setObject(icon, forKey: key)
        return icon
    }

    func fileIcon(path: String) -> NSImage {
        let key = path as NSString
        if let cached = fileCache.object(forKey: key) { return cached }
        let icon = NSWorkspace.shared.icon(forFile: path)
        icon.size = NSSize(width: 32, height: 32)
        fileCache.setObject(icon, forKey: key)
        return icon
    }
}

// MARK: - History Store

final class HistoryStore: ObservableObject {
    @Published private(set) var items: [ClipItem] = []

    let dir: URL
    let imagesDir: URL
    let richDir: URL
    private let indexURL: URL
    private let fm = FileManager.default

    // Two-tier bounded image caches
    private let thumbnailCache = NSCache<NSString, NSImage>()
    private let fullImageCache = NSCache<NSString, NSImage>()

    // Fast in-memory folded search index
    private var searchIndex: [UUID: String] = [:]

    // Debounced background persistence
    private let ioQueue = DispatchQueue(label: "com.fastcut.history.io", qos: .utility)
    private var saveWorkItem: DispatchWorkItem?
    private var isDirty = false

    init() {
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dir = base.appendingPathComponent("FastCut", isDirectory: true)
        imagesDir = dir.appendingPathComponent("images", isDirectory: true)
        richDir = dir.appendingPathComponent("rich", isDirectory: true)
        indexURL = dir.appendingPathComponent("history.json")

        thumbnailCache.countLimit = 260
        thumbnailCache.totalCostLimit = 24 * 1024 * 1024
        fullImageCache.countLimit = 12
        fullImageCache.totalCostLimit = 96 * 1024 * 1024

        try? fm.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: richDir, withIntermediateDirectories: true)
        load()
    }

    var firstUnpinnedIndex: Int {
        items.firstIndex(where: { !$0.isPinned }) ?? items.count
    }

    var pinnedCount: Int { firstUnpinnedIndex }
    var unpinnedCount: Int { items.count - firstUnpinnedIndex }

    // MARK: - Adding Items

    @discardableResult
    func addText(_ raw: String, rtfData: Data? = nil, metadata: CopyMetadata = CopyMetadata()) -> ClipItem? {
        guard !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let hash = "t:" + sha256Hex(Data(raw.utf8))

        var rtfName: String? = nil
        if let rtf = rtfData, rtf.count <= 1_048_576 {
            let fname = sha256Hex(Data(raw.utf8)) + ".rtf"
            let url = richDir.appendingPathComponent(fname)
            if (try? rtf.write(to: url, options: .atomic)) != nil {
                rtfName = fname
            }
        }

        let metrics = Self.computeTextMetrics(raw)
        let item = ClipItem(
            kind: .text,
            text: raw,
            contentHash: hash,
            rtfFile: rtfName,
            sourceAppBundleID: metadata.sourceAppBundleID,
            sourceAppName: metadata.sourceAppName,
            charCount: metrics.chars,
            wordCount: metrics.words,
            lineCount: metrics.lines,
            byteSize: metrics.bytes
        )
        return upsert(item)
    }

    @discardableResult
    func addImage(pngData: Data, metadata: CopyMetadata = CopyMetadata(), runAutoOCR: Bool = true) -> ClipItem? {
        let rawHash = sha256Hex(pngData)
        let hash = "i:" + rawHash
        if let idx = items.firstIndex(where: { $0.contentHash == hash }) {
            refreshSourceIfNeeded(at: idx, metadata: metadata)
            moveToFront(index: idx)
            return items.first(where: { $0.contentHash == hash })
        }

        let fname = rawHash + ".png"
        let url = imagesDir.appendingPathComponent(fname)
        if !fm.fileExists(atPath: url.path) {
            do {
                try pngData.write(to: url, options: .atomic)
            } catch {
                NSLog("FastCut: image write failed \(error)")
                return nil
            }
        }

        let dims = Self.readPixelDimensions(from: pngData)
        let item = ClipItem(
            kind: .image,
            imageFile: fname,
            contentHash: hash,
            sourceAppBundleID: metadata.sourceAppBundleID,
            sourceAppName: metadata.sourceAppName,
            imageWidth: dims?.width,
            imageHeight: dims?.height,
            byteSize: pngData.count
        )
        let inserted = upsert(item)

        if runAutoOCR {
            OCRService.shared.recognize(imageURL: url) { [weak self] text in
                self?.updateOCR(id: inserted.id, text: text)
            }
        }
        return inserted
    }

    @discardableResult
    func addFiles(paths: [String], metadata: CopyMetadata = CopyMetadata()) -> ClipItem? {
        let clean = paths.filter { !$0.isEmpty }
        guard !clean.isEmpty else { return nil }
        let hash = "f:" + sha256Hex(Data(clean.sorted().joined(separator: "\0").utf8))

        var totalBytes = 0
        for p in clean {
            let u = URL(fileURLWithPath: p)
            if let sz = try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                totalBytes += sz
            }
        }

        let display = clean.map { URL(fileURLWithPath: $0).lastPathComponent }.joined(separator: ", ")
        let item = ClipItem(
            kind: .file,
            text: display,
            contentHash: hash,
            filePaths: clean,
            sourceAppBundleID: metadata.sourceAppBundleID,
            sourceAppName: metadata.sourceAppName,
            byteSize: totalBytes > 0 ? totalBytes : nil
        )
        return upsert(item)
    }

    @discardableResult
    private func upsert(_ item: ClipItem) -> ClipItem {
        if let idx = items.firstIndex(where: { $0.contentHash == item.contentHash }) {
            let oldRTF = items[idx].rtfFile
            items[idx].rtfFile = item.rtfFile
            if let old = oldRTF, old != item.rtfFile,
               !items.contains(where: { $0.rtfFile == old }) {
                try? fm.removeItem(at: richDir.appendingPathComponent(old))
            }
            refreshSourceIfNeeded(at: idx, metadata: CopyMetadata(
                sourceAppBundleID: item.sourceAppBundleID,
                sourceAppName: item.sourceAppName
            ))
            let id = items[idx].id
            moveToFront(index: idx)
            return items.first(where: { $0.id == id }) ?? item
        } else {
            let insertIdx = firstUnpinnedIndex
            items.insert(item, at: insertIdx)
            rebuildSearchEntry(for: item)
            trimItemsOnly()
            scheduleSave()
            return item
        }
    }

    private func refreshSourceIfNeeded(at idx: Int, metadata: CopyMetadata) {
        guard idx >= 0, idx < items.count else { return }
        if let bid = metadata.sourceAppBundleID { items[idx].sourceAppBundleID = bid }
        if let name = metadata.sourceAppName { items[idx].sourceAppName = name }
        rebuildSearchEntry(for: items[idx])
    }

    // MARK: - Mutating & Pinning

    func moveToFront(_ item: ClipItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        moveToFront(index: idx)
    }

    private func moveToFront(index: Int) {
        guard index >= 0, index < items.count else { return }
        if items[index].isPinned {
            // Preserve stable pinned slot order so ⌘1, ⌘2 muscle memory never shifts!
            items[index].date = Date()
            scheduleSave()
            return
        }
        var it = items.remove(at: index)
        it.date = Date()
        let target = firstUnpinnedIndex
        items.insert(it, at: target)
        scheduleSave()
    }

    func togglePin(_ item: ClipItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        var it = items.remove(at: idx)
        if it.isPinned {
            it.isPinned = false
            it.pinnedAt = nil
            // Reinsert into unpinned section sorted by date descending
            let unpinnedStart = items.firstIndex(where: { !$0.isPinned }) ?? items.count
            var dest = items.count
            for i in unpinnedStart..<items.count {
                if items[i].date <= it.date {
                    dest = i
                    break
                }
            }
            items.insert(it, at: dest)
        } else {
            it.isPinned = true
            it.pinnedAt = Date()
            // Append to end of pinned block so existing pinned shortcuts stay fixed
            let dest = items.firstIndex(where: { !$0.isPinned }) ?? items.count
            items.insert(it, at: dest)
        }
        rebuildSearchEntry(for: it)
        trimItemsOnly()
        scheduleSave()
    }

    func updateOCR(id: UUID, text: String) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        guard items[idx].ocrText != text else { return }
        items[idx].ocrText = text
        rebuildSearchEntry(for: items[idx])
        scheduleSave()
    }

    func updateTranslation(id: UUID, text: String, lang: String, provider: String) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].translatedText = text
        items[idx].translatedLang = lang
        items[idx].translatedProvider = provider
        rebuildSearchEntry(for: items[idx])
        scheduleSave()
    }

    func remove(_ item: ClipItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        let it = items.remove(at: idx)
        searchIndex[it.id] = nil
        deleteAttachmentsIfUnreferenced(it)
        scheduleSave()
    }

    /// Clear only unpinned items; pinned items and their backing files stay safe.
    func clearUnpinned() {
        let removed = items.filter { !$0.isPinned }
        items.removeAll { !$0.isPinned }
        for it in removed {
            searchIndex[it.id] = nil
            deleteAttachmentsIfUnreferenced(it)
        }
        collectOrphanFiles()
        scheduleSave()
    }

    /// Clear everything including pinned items.
    func clearAll() {
        items.removeAll()
        searchIndex.removeAll()
        thumbnailCache.removeAllObjects()
        fullImageCache.removeAllObjects()
        if let files = try? fm.contentsOfDirectory(at: imagesDir, includingPropertiesForKeys: nil) {
            for f in files { try? fm.removeItem(at: f) }
        }
        if let files = try? fm.contentsOfDirectory(at: richDir, includingPropertiesForKeys: nil) {
            for f in files { try? fm.removeItem(at: f) }
        }
        scheduleSave()
    }

    func trim() {
        if trimItemsOnly() {
            scheduleSave()
        }
    }

    @discardableResult
    private func trimItemsOnly() -> Bool {
        let maxN = max(10, Settings.shared.maxHistory)
        let unpinnedStart = firstUnpinnedIndex
        let unpinnedTotal = items.count - unpinnedStart
        guard unpinnedTotal > maxN else { return false }
        let removeCount = unpinnedTotal - maxN
        let overflow = Array(items.suffix(removeCount))
        items.removeLast(removeCount)
        for it in overflow {
            searchIndex[it.id] = nil
            deleteAttachmentsIfUnreferenced(it)
        }
        return true
    }

    // MARK: - Search

    func matches(_ item: ClipItem, tokens: [String]) -> Bool {
        guard !tokens.isEmpty else { return true }
        let haystack = searchIndex[item.id] ?? buildSearchString(for: item)
        return tokens.allSatisfy { haystack.contains($0) }
    }

    static func tokenizeQuery(_ query: String) -> [String] {
        query
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
    }

    private func rebuildSearchEntry(for item: ClipItem) {
        searchIndex[item.id] = buildSearchString(for: item)
    }

    private func buildSearchString(for item: ClipItem) -> String {
        var parts: [String] = []
        if let t = item.text {
            parts.append(t.count > 20_000 ? String(t.prefix(20_000)) : t)
        }
        if let paths = item.filePaths {
            parts.append(paths.joined(separator: "\n"))
        }
        if let ocr = item.ocrText, !ocr.isEmpty {
            parts.append(ocr)
        }
        if let tr = item.translatedText, !tr.isEmpty {
            parts.append(tr)
        }
        if let app = item.sourceAppName, !app.isEmpty {
            parts.append(app)
        }
        parts.append(item.kind.rawValue)
        if item.isPinned { parts.append("pinned 置顶 收藏") }
        return parts
            .joined(separator: "\n")
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }

    // MARK: - Images & Attachments

    func imageURL(for item: ClipItem) -> URL? {
        guard item.kind == .image, let f = item.imageFile else { return nil }
        return imagesDir.appendingPathComponent(f)
    }

    func imageData(for item: ClipItem) -> Data? {
        guard let url = imageURL(for: item) else { return nil }
        return try? Data(contentsOf: url)
    }

    func rtfData(for item: ClipItem) -> Data? {
        guard let f = item.rtfFile else { return nil }
        return try? Data(contentsOf: richDir.appendingPathComponent(f))
    }

    /// Downsampled 160px thumbnail for fast scrolling rows & menu bar without decoding 4K bitmaps.
    func thumbnail(for item: ClipItem) -> NSImage? {
        guard item.kind == .image, let f = item.imageFile else { return nil }
        let key = f as NSString
        if let cached = thumbnailCache.object(forKey: key) { return cached }
        let url = imagesDir.appendingPathComponent(f)
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 160,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        let thumb = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        let cost = cg.width * cg.height * 4
        thumbnailCache.setObject(thumb, forKey: key, cost: cost)
        return thumb
    }

    /// Full-resolution NSImage for the Right Preview Pane.
    func fullImage(for item: ClipItem) -> NSImage? {
        guard item.kind == .image, let f = item.imageFile else { return nil }
        let key = f as NSString
        if let cached = fullImageCache.object(forKey: key) { return cached }
        let url = imagesDir.appendingPathComponent(f)
        guard let img = NSImage(contentsOf: url) else { return nil }
        let w = item.imageWidth ?? Int(img.size.width)
        let h = item.imageHeight ?? Int(img.size.height)
        fullImageCache.setObject(img, forKey: key, cost: max(1, w * h * 4))
        return img
    }

    private func deleteAttachmentsIfUnreferenced(_ item: ClipItem) {
        if let f = item.imageFile {
            let key = f as NSString
            thumbnailCache.removeObject(forKey: key)
            fullImageCache.removeObject(forKey: key)
            if !items.contains(where: { $0.imageFile == f }) {
                try? fm.removeItem(at: imagesDir.appendingPathComponent(f))
            }
        }
        if let r = item.rtfFile {
            if !items.contains(where: { $0.rtfFile == r }) {
                try? fm.removeItem(at: richDir.appendingPathComponent(r))
            }
        }
    }

    // MARK: - Persistence (Debounced Async + Flush on Quit)

    func scheduleSave(debounce: TimeInterval = 0.35) {
        isDirty = true
        saveWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.isDirty else { return }
            let snapshot = self.items
            let targetURL = self.indexURL
            self.isDirty = false
            self.ioQueue.async {
                Self.writeSnapshot(snapshot, to: targetURL)
            }
        }
        saveWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + debounce, execute: work)
    }

    func flushIfNeeded() {
        saveWorkItem?.cancel()
        saveWorkItem = nil
        guard isDirty else { return }
        let snapshot = items
        let targetURL = indexURL
        isDirty = false
        ioQueue.sync {
            Self.writeSnapshot(snapshot, to: targetURL)
        }
    }

    private static func writeSnapshot(_ snapshot: [ClipItem], to url: URL) {
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: .atomic)
        } catch {
            NSLog("FastCut: history save failed \(error)")
        }
    }

    private func load() {
        guard fm.fileExists(atPath: indexURL.path) else { return }
        guard let data = try? Data(contentsOf: indexURL) else {
            NSLog("FastCut: history read failed; leaving existing file untouched")
            return
        }
        do {
            let lossy = try JSONDecoder().decode([LossyElement<ClipItem>].self, from: data)
            var loaded = lossy.compactMap(\.value).filter { it in
                guard it.kind == .image else { return true }
                guard let f = it.imageFile else { return false }
                return fm.fileExists(atPath: imagesDir.appendingPathComponent(f).path)
            }

            // Backfill metrics for migrated v1.0.x items
            var didBackfill = false
            for i in loaded.indices {
                if loaded[i].kind == .text, loaded[i].charCount == nil, let s = loaded[i].text {
                    let m = Self.computeTextMetrics(s)
                    loaded[i].charCount = m.chars
                    loaded[i].wordCount = m.words
                    loaded[i].lineCount = m.lines
                    loaded[i].byteSize = m.bytes
                    didBackfill = true
                } else if loaded[i].kind == .image, loaded[i].imageWidth == nil, let f = loaded[i].imageFile {
                    let u = imagesDir.appendingPathComponent(f)
                    if let dims = Self.readPixelDimensions(at: u) {
                        loaded[i].imageWidth = dims.width
                        loaded[i].imageHeight = dims.height
                    }
                    if let sz = try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                        loaded[i].byteSize = sz
                    }
                    didBackfill = true
                }
            }

            // Partition: pinned (sorted by pinnedAt) then unpinned (sorted by date descending)
            let pinned = loaded.filter(\.isPinned).sorted { ($0.pinnedAt ?? $0.date) < ($1.pinnedAt ?? $1.date) }
            let unpinned = loaded.filter { !$0.isPinned }.sorted { $0.date > $1.date }
            items = pinned + unpinned

            searchIndex.removeAll(keepingCapacity: true)
            for it in items {
                rebuildSearchEntry(for: it)
            }
            collectOrphanFiles()
            if didBackfill { scheduleSave(debounce: 1.0) }

            // Lazily backfill OCR for up to 20 legacy images that have never run OCR
            let pendingOCR = items.filter { $0.kind == .image && $0.ocrText == nil }.prefix(20)
            for it in pendingOCR {
                if let url = imageURL(for: it) {
                    OCRService.shared.recognize(imageURL: url) { [weak self] text in
                        self?.updateOCR(id: it.id, text: text)
                    }
                }
            }
        } catch {
            let stamp = Int(Date().timeIntervalSince1970)
            let backup = indexURL.appendingPathExtension("corrupt-\(stamp)")
            do {
                try fm.moveItem(at: indexURL, to: backup)
                NSLog("FastCut: history decode failed, backed up to \(backup.lastPathComponent): \(error)")
            } catch {
                NSLog("FastCut: history decode failed and backup failed: \(error)")
            }
        }
    }

    private func collectOrphanFiles() {
        let refImages = Set(items.compactMap(\.imageFile))
        if let files = try? fm.contentsOfDirectory(at: imagesDir, includingPropertiesForKeys: nil) {
            for f in files where !refImages.contains(f.lastPathComponent) {
                try? fm.removeItem(at: f)
            }
        }
        let refRich = Set(items.compactMap(\.rtfFile))
        if let files = try? fm.contentsOfDirectory(at: richDir, includingPropertiesForKeys: nil) {
            for f in files where !refRich.contains(f.lastPathComponent) {
                try? fm.removeItem(at: f)
            }
        }
    }

    // MARK: - Metric Helpers

    static func computeTextMetrics(_ s: String) -> (chars: Int, words: Int, lines: Int, bytes: Int) {
        let bytes = s.utf8.count
        let chars = s.count
        var lines = 1
        for b in s.utf8 where b == 0x0A { lines += 1 }
        if s.hasSuffix("\n") && lines > 1 { lines -= 1 }

        var words = 0
        if bytes <= 150_000 {
            s.enumerateSubstrings(in: s.startIndex..<s.endIndex, options: [.byWords]) { _, _, _, _ in
                words += 1
            }
        } else {
            words = s.split(whereSeparator: \.isWhitespace).count
        }
        return (chars, words, max(1, lines), bytes)
    }

    static func readPixelDimensions(from data: Data) -> (width: Int, height: Int)? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int,
              let h = props[kCGImagePropertyPixelHeight] as? Int else { return nil }
        return (w, h)
    }

    static func readPixelDimensions(at url: URL) -> (width: Int, height: Int)? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int,
              let h = props[kCGImagePropertyPixelHeight] as? Int else { return nil }
        return (w, h)
    }
}
