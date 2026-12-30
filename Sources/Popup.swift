import AppKit
import SwiftUI
import Carbon.HIToolbox

/// Borderless floating panel allowed to become key so the search field receives keyboard input.
final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// Filter categories shown in the popup's category strip.
enum ClipCategory: String, CaseIterable, Identifiable {
    case all
    case pinned
    case text
    case images
    case links
    case files
    case colors

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .all:    return "square.grid.2x2"
        case .pinned: return "pin.fill"
        case .text:   return "text.alignleft"
        case .images: return "photo"
        case .links:  return "link"
        case .files:  return "folder"
        case .colors: return "paintpalette"
        }
    }

    var title: String {
        switch self {
        case .all:    return L10n.tr("All", "全部", "すべて", "전체")
        case .pinned: return L10n.tr("Pinned", "收藏", "ピン留め", "고정")
        case .text:   return L10n.tr("Text", "文本", "テキスト", "텍스트")
        case .images: return L10n.tr("Images", "图片", "画像", "이미지")
        case .links:  return L10n.tr("Links", "链接", "リンク", "링크")
        case .files:  return L10n.tr("Files", "文件", "ファイル", "파일")
        case .colors: return L10n.tr("Colors", "颜色", "カラー", "색상")
        }
    }

    func matches(_ item: ClipItem) -> Bool {
        switch self {
        case .all:
            return true
        case .pinned:
            return item.isPinned
        case .images:
            return item.kind == .image
        case .files:
            if item.kind == .file { return true }
            if item.kind == .text, case .filePath = ClipContent.classify(item.text ?? "") { return true }
            return false
        case .links:
            guard item.kind == .text else { return false }
            if case .url = ClipContent.classify(item.text ?? "") { return true }
            return false
        case .colors:
            guard item.kind == .text else { return false }
            if case .color = ClipContent.classify(item.text ?? "") { return true }
            return false
        case .text:
            return item.kind == .text
        }
    }
}

/// Actions dispatched from the popup to AppDelegate.
enum ClipAction {
    case pasteDefault
    case pastePlainOrAlt
    case copyOnly
    case openOrReveal
    case pasteTranslatedText(String)
}

enum FileAvailability: Equatable {
    case available
    case partial(found: Int, total: Int)
    case missing
}

/// View-model backing the split-pane popup's SwiftUI content.
final class PopupModel: ObservableObject {
    @Published var query: String = "" {
        didSet {
            translationFocusActive = false
            selectedID = current.first?.id
        }
    }
    @Published var category: ClipCategory = .all {
        didSet {
            translationFocusActive = false
            selectedID = current.first?.id
        }
    }
    @Published var selectedID: UUID?
    @Published var focusTick: Int = 0
    @Published var languageTick: Int = 0

    // Async file existence map (populated off main thread so network mounts never stall scroll)
    @Published var fileStatuses: [UUID: FileAvailability] = [:]

    // Live AI Translation state
    @Published var isTranslating: Bool = false
    @Published var translatingItemID: UUID? = nil
    @Published var streamingTranslation: String = ""
    @Published var translationError: String? = nil
    @Published var activeProviderBadge: String = ""
    @Published var targetLang: TranslationTargetLang = Settings.shared.defaultTargetLang
    @Published var translationFocusActive: Bool = false

    // Transient feedback toast
    @Published var toastMessage: String? = nil
    private var toastWorkItem: DispatchWorkItem?

    unowned let store: HistoryStore
    weak var monitor: ClipboardMonitor?

    var onAction: ((ClipItem, ClipAction) -> Void)?
    var onDelete: ((ClipItem) -> Void)?
    var onClose: (() -> Void)?
    var onRequestScreenshotTranslate: (() -> Void)?
    var onOpenPreferences: (() -> Void)?

    init(store: HistoryStore, monitor: ClipboardMonitor? = nil) {
        self.store = store
        self.monitor = monitor
        NotificationCenter.default.addObserver(forName: .fcLanguageChanged, object: nil, queue: .main) { [weak self] _ in
            self?.languageTick &+= 1
        }
    }

    func filtered(_ items: [ClipItem]) -> [ClipItem] {
        let tokens = HistoryStore.tokenizeQuery(query)
        return items.filter { item in
            category.matches(item) && store.matches(item, tokens: tokens)
        }
    }

    var current: [ClipItem] { filtered(store.items) }

    var selectedItem: ClipItem? {
        guard let id = selectedID else { return current.first }
        return current.first(where: { $0.id == id }) ?? store.items.first(where: { $0.id == id })
    }

    /// Displayed translation for `item` (either in-flight streaming text or persisted cached translation).
    func displayedTranslation(for item: ClipItem) -> String? {
        if translatingItemID == item.id && (isTranslating || !streamingTranslation.isEmpty) {
            return streamingTranslation.isEmpty ? nil : streamingTranslation
        }
        return item.translatedText
    }

    func selectFirst() {
        selectedID = current.first?.id
    }

    func select(item: ClipItem) {
        if selectedID != item.id {
            translationFocusActive = false
            translationError = nil
            selectedID = item.id
        }
    }

    func move(_ delta: Int) {
        let items = current
        guard !items.isEmpty else { selectedID = nil; return }
        let cur = items.firstIndex { $0.id == selectedID } ?? 0
        let next = min(max(cur + delta, 0), items.count - 1)
        if items[next].id != selectedID {
            translationFocusActive = false
            translationError = nil
            selectedID = items[next].id
        }
    }

    func cycleCategory(_ delta: Int) {
        let all = ClipCategory.allCases
        guard let idx = all.firstIndex(of: category) else { return }
        let next = (idx + delta + all.count) % all.count
        category = all[next]
    }

    // MARK: - Actions

    func confirmPrimary() {
        guard let item = selectedItem else { return }
        if translationFocusActive,
           let tr = displayedTranslation(for: item),
           !tr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !isTranslating {
            onAction?(item, .pasteTranslatedText(tr))
            return
        }
        onAction?(item, .pasteDefault)
    }

    func confirmSecondary() {
        guard let item = selectedItem else { return }
        if translationFocusActive {
            // When translation is active, ⇧↩ pastes the original item!
            onAction?(item, .pasteDefault)
            return
        }
        onAction?(item, .pastePlainOrAlt)
    }

    func performActionOnSelected(_ action: ClipAction) {
        guard let item = selectedItem else { return }
        onAction?(item, action)
    }

    func confirmAt(_ index: Int) {
        let items = current
        guard index >= 0, index < items.count else { return }
        onAction?(items[index], .pasteDefault)
    }

    func togglePinSelection() {
        guard let item = selectedItem else { return }
        let willPin = !item.isPinned
        store.togglePin(item)
        selectedID = item.id
        showToast(willPin
            ? L10n.tr("Pinned", "已置顶收藏", "ピン留めしました", "고정됨")
            : L10n.tr("Unpinned", "已取消置顶", "ピン留めを解除しました", "고정 해제됨"))
    }

    func deleteSelection() {
        let items = current
        guard let id = selectedID, let idx = items.firstIndex(where: { $0.id == id }) else { return }
        if translatingItemID == id { stopTranslation() }
        onDelete?(items[idx])
        let after = current
        selectedID = after.isEmpty ? nil : after[min(idx, after.count - 1)].id
        showToast(L10n.tr("Deleted", "已删除", "削除しました", "삭제됨"))
    }

    func copyRawStringToClipboard(_ text: String, toast: String? = nil) {
        guard !text.isEmpty else { NSSound.beep(); return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
        monitor?.ignoreCurrentChange()
        showToast(toast ?? L10n.tr("✓ Copied", "✓ 已复制", "✓ コピーしました", "✓ 복사됨"))
    }

    func copySelectedOrTranslation() {
        guard let item = selectedItem else { return }
        if translationFocusActive,
           let tr = displayedTranslation(for: item),
           !tr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            copyRawStringToClipboard(
                tr,
                toast: L10n.tr("✓ Copied translation", "✓ 已复制译文", "✓ 翻訳をコピーしました", "✓ 번역 복사됨")
            )
            return
        }
        switch item.kind {
        case .text:
            copyRawStringToClipboard(item.text ?? "")
        case .file:
            let existing = (item.filePaths ?? []).filter { FileManager.default.fileExists(atPath: $0) }
            if !existing.isEmpty {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.writeObjects(existing.map { URL(fileURLWithPath: $0) as NSURL })
                monitor?.ignoreCurrentChange()
                showToast(L10n.tr("✓ Copied file(s)", "✓ 已复制文件", "✓ ファイルをコピーしました", "✓ 파일 복사됨"))
            } else {
                copyRawStringToClipboard((item.filePaths ?? []).joined(separator: "\n"))
            }
        case .image:
            if let data = store.imageData(for: item) {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setData(data, forType: .png)
                monitor?.ignoreCurrentChange()
                showToast(L10n.tr("✓ Copied image", "✓ 已复制图片", "✓ 画像をコピーしました", "✓ 이미지 복사됨"))
            }
        }
    }

    func pasteDisplayedTranslationIfAvailable() -> Bool {
        guard let item = selectedItem,
              !isTranslating,
              let tr = displayedTranslation(for: item),
              !tr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        onAction?(item, .pasteTranslatedText(tr))
        return true
    }

    func copyOCROrAlt() {
        guard let item = selectedItem else { return }
        if item.kind == .image {
            if let ocr = item.ocrText {
                if !ocr.isEmpty {
                    copyRawStringToClipboard(
                        ocr,
                        toast: L10n.tr("✓ Copied OCR text", "✓ 已复制图中文字", "✓ OCR テキストをコピー", "✓ OCR 텍스트 복사됨")
                    )
                } else {
                    NSSound.beep()
                    showToast(L10n.tr("No text detected in image", "图片中未识别到文字", "画像内に文字が見つかりません", "이미지에서 텍스트를 찾지 못함"))
                }
            } else if let url = store.imageURL(for: item) {
                OCRService.shared.recognize(imageURL: url) { [weak self] text in
                    guard let self else { return }
                    self.store.updateOCR(id: item.id, text: text)
                    if !text.isEmpty {
                        self.copyRawStringToClipboard(
                            text,
                            toast: L10n.tr("✓ Copied OCR text", "✓ 已复制图中文字", "✓ OCR テキストをコピー", "✓ OCR 텍스트 복사됨")
                        )
                    } else {
                        NSSound.beep()
                        self.showToast(L10n.tr("No text detected in image", "图片中未识别到文字", "画像内に文字が見つかりません", "이미지에서 텍스트를 찾지 못함"))
                    }
                }
            }
        } else if item.kind == .file {
            copyRawStringToClipboard(
                (item.filePaths ?? []).joined(separator: "\n"),
                toast: L10n.tr("✓ Copied file path(s)", "✓ 已复制文件路径", "✓ パスをコピーしました", "✓ 경로 복사됨")
            )
        } else if let s = item.text, case .color(let c) = ClipContent.classify(s) {
            let formats = ClipContent.colorFormats(c)
            copyRawStringToClipboard(formats.rgb, toast: "✓ \(formats.rgb)")
        }
    }

    // MARK: - AI Translation Flow

    func cycleTargetLanguage() {
        let all = TranslationTargetLang.allCases
        let idx = all.firstIndex(of: targetLang) ?? 0
        targetLang = all[(idx + 1) % all.count]
        if selectedItem != nil {
            triggerTranslation(forceReRun: true)
        }
    }

    func stopTranslation() {
        AITranslator.shared.cancel()
        isTranslating = false
        translatingItemID = nil
        streamingTranslation = ""
    }

    func triggerTranslation(for explicitItem: ClipItem? = nil, forceReRun: Bool = false, useDeepVision: Bool = false) {
        guard let item = explicitItem ?? selectedItem else { return }
        selectedID = item.id
        translationFocusActive = true
        translationError = nil

        switch item.kind {
        case .text, .file:
            let src = item.text ?? (item.filePaths?.joined(separator: "\n") ?? "")
            runTextTranslation(item: item, sourceText: src, forceReRun: forceReRun)

        case .image:
            guard let imgURL = store.imageURL(for: item) else { return }
            if useDeepVision {
                runMultimodalImageTranslation(item: item, imageURL: imgURL)
                return
            }
            if let existingOCR = item.ocrText {
                if !existingOCR.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    runTextTranslation(item: item, sourceText: existingOCR, forceReRun: forceReRun)
                } else {
                    // Vision OCR found 0 text -> automatically fall back to Multimodal Deep Vision!
                    runMultimodalImageTranslation(item: item, imageURL: imgURL, forceReRun: forceReRun)
                }
            } else {
                // OCR has not run yet (e.g., fresh screenshot capture) -> run Vision OCR (~140ms) then translate!
                isTranslating = true
                translatingItemID = item.id
                streamingTranslation = ""
                activeProviderBadge = "Vision OCR"
                OCRService.shared.recognize(imageURL: imgURL) { [weak self] recognized in
                    guard let self else { return }
                    self.store.updateOCR(id: item.id, text: recognized)
                    let updated = self.store.items.first(where: { $0.id == item.id }) ?? item
                    if !recognized.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        self.runTextTranslation(item: updated, sourceText: recognized, forceReRun: true)
                    } else {
                        self.runMultimodalImageTranslation(item: updated, imageURL: imgURL)
                    }
                }
            }
        }
    }

    private func runTextTranslation(item: ClipItem, sourceText: String, forceReRun: Bool) {
        let trimmed = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            isTranslating = false
            translationError = AITranslationError.noSourceText.localizedDescription
            return
        }

        let resolved = targetLang.resolve(forSource: trimmed)
        if !forceReRun,
           let cached = item.translatedText, !cached.isEmpty,
           item.translatedLang == resolved.rawValue {
            isTranslating = false
            translatingItemID = nil
            streamingTranslation = ""
            activeProviderBadge = item.translatedProvider ?? Settings.shared.aiProvider.shortBadge
            return
        }

        isTranslating = true
        translatingItemID = item.id
        streamingTranslation = ""
        translationError = nil

        AITranslator.shared.translateText(
            trimmed,
            target: targetLang,
            onProviderResolved: { [weak self] badge, _ in
                self?.activeProviderBadge = badge
            },
            onStreamUpdate: { [weak self] partial in
                guard let self, self.translatingItemID == item.id else { return }
                self.streamingTranslation = partial
            },
            completion: { [weak self] result in
                guard let self, self.translatingItemID == item.id else { return }
                self.isTranslating = false
                switch result {
                case .success(let out):
                    self.activeProviderBadge = out.providerBadge
                    self.store.updateTranslation(
                        id: item.id,
                        text: out.translatedText,
                        lang: out.resolvedLang.rawValue,
                        provider: out.providerBadge
                    )
                    self.translatingItemID = nil
                    self.streamingTranslation = ""
                case .failure(let err):
                    if err is CancellationError { return }
                    self.streamingTranslation = ""
                    self.translationError = err.localizedDescription
                }
            }
        )
    }

    private func runMultimodalImageTranslation(item: ClipItem, imageURL: URL, forceReRun: Bool = true) {
        let resolvedTarget: TranslationTargetLang = {
            if targetLang != .auto { return targetLang }
            switch Settings.shared.language.resolved {
            case .ja: return .ja
            case .ko: return .ko
            default:  return .zhHans
            }
        }()
        if !forceReRun,
           let cached = item.translatedText, !cached.isEmpty,
           item.translatedLang == resolvedTarget.rawValue {
            isTranslating = false
            translatingItemID = nil
            streamingTranslation = ""
            activeProviderBadge = item.translatedProvider ?? "Antigravity · Vision"
            return
        }

        isTranslating = true
        translatingItemID = item.id
        streamingTranslation = ""
        translationError = nil
        activeProviderBadge = "Antigravity · Vision"

        AITranslator.shared.translateImageMultimodal(
            imageURL: imageURL,
            target: targetLang,
            onProviderResolved: { [weak self] badge, _ in
                self?.activeProviderBadge = badge
            },
            completion: { [weak self] result in
                guard let self, self.translatingItemID == item.id else { return }
                self.isTranslating = false
                switch result {
                case .success(let out):
                    self.activeProviderBadge = out.providerBadge
                    self.store.updateTranslation(
                        id: item.id,
                        text: out.ocrAndTranslation,
                        lang: out.resolvedLang.rawValue,
                        provider: out.providerBadge
                    )
                    self.translatingItemID = nil
                    self.streamingTranslation = ""
                case .failure(let err):
                    if err is CancellationError { return }
                    self.streamingTranslation = ""
                    self.translationError = err.localizedDescription
                }
            }
        )
    }

    // MARK: - File Status & Toasts

    func refreshFileStatusesAsync() {
        let fileItems = store.items.filter { $0.kind == .file }
        guard !fileItems.isEmpty else { return }
        DispatchQueue.global(qos: .utility).async { [weak self] in
            var map: [UUID: FileAvailability] = [:]
            let fm = FileManager.default
            for it in fileItems {
                let paths = it.filePaths ?? []
                guard !paths.isEmpty else { map[it.id] = .missing; continue }
                let found = paths.filter { fm.fileExists(atPath: $0) }.count
                if found == paths.count {
                    map[it.id] = .available
                } else if found == 0 {
                    map[it.id] = .missing
                } else {
                    map[it.id] = .partial(found: found, total: paths.count)
                }
            }
            DispatchQueue.main.async {
                self?.fileStatuses = map
            }
        }
    }

    func showToast(_ msg: String) {
        toastWorkItem?.cancel()
        withAnimation(.easeOut(duration: 0.15)) {
            toastMessage = msg
        }
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeIn(duration: 0.2)) {
                self?.toastMessage = nil
            }
        }
        toastWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6, execute: work)
    }
}

// MARK: - Popup Window Controller

final class PopupController: NSObject, NSWindowDelegate {
    let store: HistoryStore
    let model: PopupModel
    private let panel: KeyPanel
    private var keyMonitor: Any?
    private(set) var previousApp: NSRunningApplication?
    private var ephemeralScreenshotID: UUID? = nil

    var onAction: ((ClipItem, ClipAction) -> Void)?
    var onRequestScreenshotTranslate: (() -> Void)?
    var onOpenPreferences: (() -> Void)?

    static let panelSize = NSSize(width: 780, height: 500)

    init(store: HistoryStore, monitor: ClipboardMonitor) {
        self.store = store
        self.model = PopupModel(store: store, monitor: monitor)
        self.panel = KeyPanel(
            contentRect: NSRect(origin: .zero, size: Self.panelSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        super.init()

        model.onAction = { [weak self] item, action in
            self?.dispatchAction(item: item, action: action)
        }
        model.onClose = { [weak self] in self?.hide() }
        model.onDelete = { [weak self] item in self?.store.remove(item) }
        model.onRequestScreenshotTranslate = { [weak self] in
            self?.onRequestScreenshotTranslate?()
        }
        model.onOpenPreferences = { [weak self] in
            self?.hide()
            self?.onOpenPreferences?()
        }

        panel.isFloatingPanel = true
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.animationBehavior = .utilityWindow
        panel.delegate = self

        let root = HistoryView(store: store, monitor: monitor, model: model)
        let host = NSHostingView(rootView: root)
        host.frame = NSRect(origin: .zero, size: Self.panelSize)
        panel.contentView = host
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() { panel.isVisible ? hide() : show() }

    func show(
        preservingPreviousApp: NSRunningApplication? = nil,
        initialItem: ClipItem? = nil,
        autoTranslate: Bool = false,
        ephemeralScreenshot: Bool = false
    ) {
        cleanupEphemeralScreenshotIfNeeded()
        if let app = preservingPreviousApp {
            previousApp = app
        } else if NSWorkspace.shared.frontmostApplication?.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = NSWorkspace.shared.frontmostApplication
        }

        ephemeralScreenshotID = ephemeralScreenshot ? initialItem?.id : nil
        AITranslator.shared.prewarm()
        model.targetLang = Settings.shared.defaultTargetLang
        model.translationError = nil
        model.translatingItemID = nil
        model.streamingTranslation = ""
        model.translationFocusActive = false
        model.category = .all
        model.query = ""

        if let initialItem {
            model.selectedID = initialItem.id
        } else {
            model.selectFirst()
        }
        model.refreshFileStatusesAsync()

        position()
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        model.focusTick &+= 1
        installKeyMonitor()

        if autoTranslate, let initialItem {
            model.triggerTranslation(for: initialItem, forceReRun: true)
        }
    }

    func hide() {
        if model.isTranslating {
            model.stopTranslation()
        }
        removeKeyMonitor()
        panel.orderOut(nil)
        cleanupEphemeralScreenshotIfNeeded()
    }

    func cleanupEphemeralScreenshotIfNeeded() {
        guard let id = ephemeralScreenshotID else { return }
        ephemeralScreenshotID = nil
        if let item = store.items.first(where: { $0.id == id }), !item.isPinned {
            store.remove(item)
        }
    }

    private func canOpenTextItem(_ raw: String) -> Bool {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return false }
        let lower = s.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") || lower.hasPrefix("www.") { return true }
        let expanded = (s as NSString).expandingTildeInPath
        if (s.hasPrefix("/") || s.hasPrefix("~/")), FileManager.default.fileExists(atPath: expanded) { return true }
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue),
           let match = detector.firstMatch(in: s, options: [], range: NSRange(s.startIndex..., in: s)),
           match.url != nil { return true }
        return false
    }

    private func dispatchAction(item: ClipItem, action: ClipAction) {
        // Pre-validate actions BEFORE hiding popup so user gets clear inline toast feedback
        switch action {
        case .pasteDefault, .copyOnly:
            if item.kind == .file {
                let existing = (item.filePaths ?? []).filter { FileManager.default.fileExists(atPath: $0) }
                if existing.isEmpty {
                    NSSound.beep()
                    model.showToast(L10n.tr(
                        "File moved/deleted — press ⇧↩ to paste path",
                        "文件已移动或删除 —— 按 ⇧↩ 可粘贴路径文本",
                        "ファイルが見つかりません（⇧↩ でパスを貼り付け）",
                        "파일이 이동/삭제됨 — ⇧↩로 경로 붙여넣기"
                    ))
                    return
                }
            }
        case .pastePlainOrAlt:
            if item.kind == .image, let ocr = item.ocrText, ocr.isEmpty {
                NSSound.beep()
                model.showToast(L10n.tr(
                    "No OCR text detected in this image",
                    "该图片中未识别到可粘贴的文字",
                    "この画像には認識された文字がありません",
                    "이 이미지에서 텍스트가 감지되지 않았습니다"
                ))
                return
            }
        case .openOrReveal:
            if item.kind == .text, !canOpenTextItem(item.text ?? "") {
                NSSound.beep()
                model.showToast(L10n.tr(
                    "No link or existing path to open",
                    "当前文本中没有可打开的链接或本地路径",
                    "開けるリンクまたはパスがありません",
                    "열 수 있는 링크나 경로가 없습니다"
                ))
                return
            }
        case .pasteTranslatedText:
            break
        }
        hide()
        onAction?(item, action)
    }

    private func position() {
        let size = Self.panelSize
        panel.setContentSize(size)
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return }
        let safe = visible.insetBy(dx: 16, dy: 16)
        let rawX = visible.midX - size.width / 2
        let rawY = visible.midY - size.height / 2 + visible.height * 0.06
        let x = min(max(rawX, safe.minX), max(safe.minX, safe.maxX - size.width))
        let y = min(max(rawY, safe.minY), max(safe.minY, safe.maxY - size.height))
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    // MARK: - Keyboard Handling (CJK IME Safe + Strict Modifier Masking)

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.panel.isVisible else { return event }

            let mods = event.modifierFlags.intersection([.command, .shift, .option, .control])
            let isComposingIME = (self.panel.firstResponder as? NSTextInputClient)?.hasMarkedText() == true
            let isSearchFieldActive = self.panel.firstResponder is NSTextView
            let hasSearchSelection = ((self.panel.firstResponder as? NSTextView)?.selectedRange().length ?? 0) > 0
            let hasPreviewTextSelection: Bool = {
                guard !isSearchFieldActive,
                      let validator = self.panel.firstResponder as? NSUserInterfaceValidations else { return false }
                let dummy = NSMenuItem(title: "", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
                return validator.validateUserInterfaceItem(dummy)
            }()

            // 1. ⌘1–⌘9 quick paste (strictly Command only, so ⌘⇧3 / ⌘⇧4 system screenshots never collide!)
            if mods == [.command],
               let ch = event.charactersIgnoringModifiers, let n = Int(ch), (1...9).contains(n) {
                self.model.confirmAt(n - 1)
                return nil
            }

            // 2. Command shortcuts (active regardless of search field cursor)
            if mods == [.command] {
                switch Int(event.keyCode) {
                case kVK_Return, kVK_ANSI_KeypadEnter:
                    if self.model.pasteDisplayedTranslationIfAvailable() {
                        return nil
                    }
                case kVK_ANSI_T:
                    // If cached translation exists and isn't focused yet, focus it in 0ms; second ⌘T re-translates!
                    let alreadyHasTr = (self.model.selectedItem?.translatedText?.isEmpty == false)
                    let shouldForce = alreadyHasTr && self.model.translationFocusActive
                    self.model.triggerTranslation(forceReRun: shouldForce)
                    return nil
                case kVK_ANSI_P:
                    self.model.togglePinSelection()
                    return nil
                case kVK_ANSI_O:
                    self.model.performActionOnSelected(.openOrReveal)
                    return nil
                case kVK_ANSI_RightBracket:
                    self.model.cycleCategory(1)
                    return nil
                case kVK_ANSI_LeftBracket:
                    self.model.cycleCategory(-1)
                    return nil
                case kVK_ANSI_Comma:
                    self.hide()
                    self.onOpenPreferences?()
                    return nil
                case kVK_ANSI_C:
                    if hasSearchSelection || hasPreviewTextSelection { return event }
                    self.model.copySelectedOrTranslation()
                    return nil
                default:
                    break
                }
            }

            if mods == [.command, .option], Int(event.keyCode) == kVK_ANSI_C {
                self.model.copyOCROrAlt()
                return nil
            }

            if mods == [.command, .shift] {
                switch Int(event.keyCode) {
                case kVK_Delete:
                    self.model.deleteSelection()
                    return nil
                case kVK_ANSI_L:
                    self.model.cycleTargetLanguage()
                    return nil
                case kVK_ANSI_T:
                    self.onRequestScreenshotTranslate?()
                    return nil
                default:
                    break
                }
            }

            // 3. CRITICAL CJK IME GUARD: When user is composing Pinyin / Kana / Hangul,
            //    let Return, Escape, Arrows, and Tab pass untouched to the input method!
            if isComposingIME {
                return event
            }

            // 4. Navigation, Category Cycling & Confirmation
            switch Int(event.keyCode) {
            case kVK_Tab:
                if mods.isEmpty {
                    self.model.cycleCategory(1); return nil
                } else if mods == [.shift] {
                    self.model.cycleCategory(-1); return nil
                }
                return event

            case kVK_DownArrow:
                if mods.isEmpty { self.model.move(1); return nil }
                if mods == [.option] { self.model.move(7); return nil }
                return event

            case kVK_UpArrow:
                if mods.isEmpty { self.model.move(-1); return nil }
                if mods == [.option] { self.model.move(-7); return nil }
                return event

            case kVK_PageDown:
                self.model.move(7); return nil

            case kVK_PageUp:
                self.model.move(-7); return nil

            case kVK_Return, kVK_ANSI_KeypadEnter:
                if mods.isEmpty {
                    self.model.confirmPrimary(); return nil
                } else if mods == [.shift] {
                    self.model.confirmSecondary(); return nil
                } else if mods == [.option] {
                    self.model.performActionOnSelected(.copyOnly); return nil
                }
                return event

            case kVK_Escape:
                if mods.isEmpty {
                    if self.model.isTranslating {
                        self.model.stopTranslation()
                    } else {
                        self.hide()
                    }
                    return nil
                }
                return event

            default:
                // If user clicked selectable text in preview pane and then starts typing or hits Backspace,
                // seamlessly restore search bar focus so keystrokes never beep!
                if !isSearchFieldActive, mods.subtracting([.shift, .option]).isEmpty {
                    self.model.focusTick &+= 1
                }
                return event
            }
        }
    }

    private func removeKeyMonitor() {
        if let m = keyMonitor {
            NSEvent.removeMonitor(m)
            keyMonitor = nil
        }
    }

    // MARK: - NSWindowDelegate

    func windowDidResignKey(_ notification: Notification) {
        if panel.isVisible { hide() }
    }
}
