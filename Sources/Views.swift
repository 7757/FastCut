import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Split-Pane Popup History View (780 × 500)

struct HistoryView: View {
    @ObservedObject var store: HistoryStore
    @ObservedObject var monitor: ClipboardMonitor
    @ObservedObject var model: PopupModel
    @ObservedObject private var settings = Settings.shared
    @FocusState private var searchFocused: Bool
    @State private var lastTapID: UUID? = nil
    @State private var lastTapTime: TimeInterval = 0

    private var items: [ClipItem] { model.filtered(store.items) }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                searchBar
                Divider().opacity(0.6)
                categoryBar
                Divider().opacity(0.6)
                splitBody
                Divider().opacity(0.6)
                footerBar
            }

            if let toast = model.toastMessage {
                Text(toast)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.black.opacity(0.82)))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
                    .padding(.bottom, 42)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: PopupController.panelSize.width, height: PopupController.panelSize.height)
        .background(
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Color(nsColor: .windowBackgroundColor).opacity(0.36)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.24), Color.primary.opacity(0.10)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
        )
        .environment(\.locale, settings.language.locale)
        .onAppear { searchFocused = true }
        .onChange(of: model.focusTick) { _, _ in searchFocused = true }
    }

    // MARK: Top Search Bar

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.secondary)

            TextField(L10n.searchPlaceholder, text: $model.query)
                .textFieldStyle(.plain)
                .font(.system(size: 15.5))
                .focused($searchFocused)

            if !model.query.isEmpty {
                Button {
                    model.query = ""
                    searchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .focusable(false)
            }

            if monitor.isPaused {
                Button {
                    monitor.resume()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "bolt.slash.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text(L10n.tr("Paused · Resume", "已暂停 · 点击恢复", "一時停止中 · 再開", "일시정지 · 재개"))
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.orange.opacity(0.14)))
                    .overlay(Capsule().strokeBorder(Color.orange.opacity(0.32), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .focusable(false)
            }

            Button {
                model.onRequestScreenshotTranslate?()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text(L10n.tr("Screenshot Translate", "截图翻译", "スクショ翻訳", "스크린샷 번역"))
                        .font(.system(size: 11.5, weight: .medium))
                    if settings.screenshotHotKeyEnabled {
                        Text(ShortcutFormatter.string(
                            keyCode: settings.screenshotHotKeyCode,
                            modifiers: settings.screenshotHotKeyModifiers
                        ))
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.06)))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color.primary.opacity(0.09), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .focusable(false)
            .help(L10n.tr("Capture screen region and translate with local AI", "框选屏幕区域并使用本地 AI 智能体翻译", "画面を範囲選択してローカル AI で翻訳", "화면 영역을 캡처하여 로컬 AI로 번역"))
        }
        .padding(.horizontal, 16)
        .frame(height: 48)
    }

    // MARK: Category Filter Strip

    private var categoryBar: some View {
        HStack(spacing: 5) {
            ForEach(ClipCategory.allCases) { cat in
                let active = model.category == cat
                HStack(spacing: 5) {
                    Image(systemName: cat.symbol)
                        .font(.system(size: 10.5, weight: .semibold))
                    Text(cat.title)
                        .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                }
                .foregroundStyle(active ? Color.white : Color.primary.opacity(0.78))
                .padding(.horizontal, 9)
                .padding(.vertical, 4.5)
                .background(
                    Capsule()
                        .fill(active ? Color.accentColor : Color.primary.opacity(0.05))
                )
                .contentShape(Capsule())
                .onTapGesture {
                    model.category = cat
                    searchFocused = true
                }
            }
            Spacer(minLength: 4)
            HStack(spacing: 3) {
                Text("⇥")
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 4.5)
                    .padding(.vertical, 1)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.07)))
                Text(L10n.tr("Filter", "切换分类", "切替", "분류"))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 34)
    }

    // MARK: Split-Pane Body

    private var splitBody: some View {
        HStack(spacing: 0) {
            leftListPane
                .frame(width: 332)
            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(width: 1)
            rightPreviewPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.primary.opacity(0.022))
        }
        .frame(maxHeight: .infinity)
    }

    @ViewBuilder
    private var leftListPane: some View {
        if items.isEmpty {
            VStack(spacing: 9) {
                Image(systemName: store.items.isEmpty ? "doc.on.clipboard" : "magnifyingglass")
                    .font(.system(size: 28))
                    .foregroundStyle(.tertiary)
                Text(store.items.isEmpty ? L10n.emptyClipboard : L10n.emptyMatches)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                            ClipRowView(
                                item: item,
                                store: store,
                                selected: item.id == model.selectedID,
                                quickIndex: index < 9 ? (index + 1) : nil,
                                fileStatus: model.fileStatuses[item.id],
                                refreshToken: model.focusTick &+ model.languageTick
                            )
                            .id(item.id)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                let now = ProcessInfo.processInfo.systemUptime
                                let isDouble = (lastTapID == item.id) && ((now - lastTapTime) <= NSEvent.doubleClickInterval)
                                lastTapID = item.id
                                lastTapTime = now
                                model.select(item: item)
                                searchFocused = true
                                if isDouble {
                                    model.confirmPrimary()
                                }
                            }
                            .contextMenu {
                                rowContextMenu(for: item)
                            }
                        }
                    }
                    .padding(7)
                }
                .onChange(of: model.selectedID) { _, sel in
                    if let sel {
                        withAnimation(.linear(duration: 0.08)) {
                            proxy.scrollTo(sel, anchor: .center)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var rightPreviewPane: some View {
        if let selected = model.selectedItem, items.contains(where: { $0.id == selected.id }) {
            ClipPreviewPane(
                item: selected,
                store: store,
                model: model,
                onRefocusSearch: { searchFocused = true }
            )
        } else {
            VStack(spacing: 10) {
                Image(systemName: "sparkles.rectangle.stack")
                    .font(.system(size: 30))
                    .foregroundStyle(.tertiary)
                Text(L10n.tr(
                    "Select an item to preview, extract OCR, or translate with AI",
                    "选择左侧记录即可预览全文、提取图片文字或调用本地 AI 翻译",
                    "項目を選択するとプレビュー・OCR 抽出・AI 翻訳が使えます",
                    "항목을 선택하여 미리보기, OCR 추출 또는 AI 번역을 실행하세요"
                ))
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: Context Menu

    @ViewBuilder
    private func rowContextMenu(for item: ClipItem) -> some View {
        Button(L10n.tr("Paste (↩)", "粘贴 (↩)", "貼り付け (↩)", "붙여넣기 (↩)")) {
            model.select(item: item)
            model.performActionOnSelected(.pasteDefault)
        }
        if item.kind == .file {
            Button(L10n.tr("Paste File Path (⇧↩)", "粘贴文件路径 (⇧↩)", "パスを貼り付け (⇧↩)", "파일 경로 붙여넣기 (⇧↩)")) {
                model.select(item: item)
                model.performActionOnSelected(.pastePlainOrAlt)
            }
            Button(L10n.tr("Reveal in Finder (⌘O)", "在访达中显示 (⌘O)", "Finder で表示 (⌘O)", "Finder에서 보기 (⌘O)")) {
                model.select(item: item)
                model.performActionOnSelected(.openOrReveal)
            }
        } else if item.kind == .image {
            Button(L10n.tr("Paste OCR Text (⇧↩)", "粘贴图中文字 (⇧↩)", "OCR テキストを貼り付け (⇧↩)", "OCR 텍스트 붙여넣기 (⇧↩)")) {
                model.select(item: item)
                model.performActionOnSelected(.pastePlainOrAlt)
            }
            Button(L10n.tr("Copy OCR Text (⌘⌥C)", "复制图中文字 (⌘⌥C)", "OCR テキストをコピー (⌘⌥C)", "OCR 텍스트 복사 (⌘⌥C)")) {
                model.select(item: item)
                model.copyOCROrAlt()
            }
        } else {
            Button(L10n.tr("Paste Plain Text (⇧↩)", "纯文本粘贴 (⇧↩)", "プレーンテキスト貼り付け (⇧↩)", "순수 텍스트로 붙여넣기 (⇧↩)")) {
                model.select(item: item)
                model.performActionOnSelected(.pastePlainOrAlt)
            }
            if case .url = ClipContent.classify(item.text ?? "") {
                Button(L10n.tr("Open Link (⌘O)", "打开链接 (⌘O)", "リンクを開く (⌘O)", "링크 열기 (⌘O)")) {
                    model.select(item: item)
                    model.performActionOnSelected(.openOrReveal)
                }
            }
        }
        Button(L10n.tr("Copy Only (⌥↩)", "仅复制不回贴 (⌥↩)", "コピーのみ (⌥↩)", "복사만 하기 (⌥↩)")) {
            model.select(item: item)
            model.performActionOnSelected(.copyOnly)
        }
        Divider()
        Button(L10n.tr("✦ AI Translate (⌘T)", "✦ AI 翻译 (⌘T)", "✦ AI 翻訳 (⌘T)", "✦ AI 번역 (⌘T)")) {
            model.triggerTranslation(for: item, forceReRun: false)
        }
        Button(item.isPinned
               ? L10n.tr("Unpin (⌘P)", "取消置顶 (⌘P)", "ピン留め解除 (⌘P)", "고정 해제 (⌘P)")
               : L10n.tr("Pin to Top (⌘P)", "置顶收藏 (⌘P)", "ピン留め (⌘P)", "상단 고정 (⌘P)")) {
            store.togglePin(item)
        }
        Divider()
        Button(L10n.tr("Delete (⌘⇧⌫)", "删除 (⌘⇧⌫)", "削除 (⌘⇧⌫)", "삭제 (⌘⇧⌫)"), role: .destructive) {
            if model.selectedID == item.id {
                model.deleteSelection()
            } else {
                store.remove(item)
            }
        }
    }

    // MARK: Footer Bar

    private var footerBar: some View {
        HStack(spacing: 12) {
            if model.translationFocusActive {
                keyHint("↩", L10n.tr("Paste Translation", "粘贴译文", "翻訳を貼付", "번역 붙여넣기"))
                keyHint("⇧↩", L10n.tr("Original", "粘贴原文", "原文を貼付", "원문 붙여넣기"))
                keyHint("⌘C", L10n.tr("Copy", "复制译文", "コピー", "복사"))
                keyHint("⌘⇧L", L10n.tr("Lang", "切换语言", "言語切替", "언어 변경"))
            } else {
                keyHint("↩", L10n.tr("Paste", "粘贴", "貼付", "붙여넣기"))
                keyHint("⌘1–9", L10n.tr("Quick", "快贴", "即貼付", "빠른 선택"))
                keyHint("⌘T", L10n.tr("AI Translate", "AI 翻译", "AI 翻訳", "AI 번역"))
                keyHint("⌘P", L10n.tr("Pin", "收藏", "ピン", "고정"))
                keyHint("⌘⇧⌫", L10n.tr("Delete", "删除", "削除", "삭제"))
            }
            Spacer(minLength: 4)
            Text(L10n.itemCount(items.count))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .font(.system(size: 11))
        .padding(.horizontal, 14)
        .frame(height: 32)
    }

    private func keyHint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Text(key)
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .padding(.horizontal, 5)
                .padding(.vertical, 1.5)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.08)))
            Text(label)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Left List Row View

private struct ClipRowView: View {
    let item: ClipItem
    let store: HistoryStore
    let selected: Bool
    let quickIndex: Int?
    let fileStatus: FileAvailability?
    let refreshToken: Int

    var body: some View {
        HStack(spacing: 10) {
            leadingVisual
            VStack(alignment: .leading, spacing: 3) {
                Text(rowTitle)
                    .lineLimit(1)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(selected ? Color.white : Color.primary)

                HStack(spacing: 4) {
                    if let appIcon = IconCache.shared.appIcon(bundleID: item.sourceAppBundleID) {
                        Image(nsImage: appIcon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 12, height: 12)
                    }
                    Text(rowSubtitle)
                        .lineLimit(1)
                        .font(.system(size: 11))
                        .foregroundStyle(selected ? Color.white.opacity(0.84) : Color.secondary)
                }
            }
            Spacer(minLength: 4)
            trailingBadges
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(selected ? Color.accentColor : Color.clear)
        )
    }

    @ViewBuilder
    private var leadingVisual: some View {
        if item.kind == .image, let thumb = store.thumbnail(for: item) {
            Image(nsImage: thumb)
                .resizable()
                .interpolation(.medium)
                .scaledToFill()
                .frame(width: 36, height: 36)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(selected ? Color.white.opacity(0.35) : Color.primary.opacity(0.12), lineWidth: 1)
                )
        } else if item.kind == .file, let firstPath = item.filePaths?.first {
            Image(nsImage: IconCache.shared.fileIcon(path: firstPath))
                .resizable()
                .scaledToFit()
                .frame(width: 32, height: 32)
                .frame(width: 36, height: 36)
        } else {
            let kind = ClipContent.classify(item.text ?? "")
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(selected ? Color.white.opacity(0.22) : kind.tint.opacity(0.15))
                .frame(width: 36, height: 36)
                .overlay {
                    if case .color(let c) = kind {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Color(nsColor: c))
                            .frame(width: 21, height: 21)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.75), lineWidth: 1)
                            )
                    } else {
                        Image(systemName: kind.symbol)
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(selected ? Color.white : kind.tint)
                    }
                }
        }
    }

    @ViewBuilder
    private var trailingBadges: some View {
        HStack(spacing: 4) {
            if item.translatedText != nil {
                Image(systemName: "sparkles")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(selected ? Color.white.opacity(0.9) : Color.purple)
            }
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(selected ? Color.white : Color.orange)
            }
            if let q = quickIndex {
                Text("⌘\(q)")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(selected ? Color.white : Color.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                            .fill(selected ? Color.white.opacity(0.22) : Color.primary.opacity(0.06))
                    )
            }
        }
    }

    private var rowTitle: String {
        switch item.kind {
        case .image:
            if let ocr = item.ocrText?.trimmingCharacters(in: .whitespacesAndNewlines), !ocr.isEmpty {
                let firstLine = ocr.components(separatedBy: .newlines).first ?? ocr
                return firstLine.count > 120 ? String(firstLine.prefix(120)) : firstLine
            }
            return L10n.tr("Image", "图片", "画像", "이미지")
        case .file:
            let paths = item.filePaths ?? []
            if paths.count == 1 {
                return URL(fileURLWithPath: paths[0]).lastPathComponent
            } else if paths.count > 1 {
                let first = URL(fileURLWithPath: paths[0]).lastPathComponent
                return "\(first) +\(paths.count - 1)"
            }
            return item.text ?? L10n.tr("File", "文件", "ファイル", "파일")
        case .text:
            // Slice prefix(300) first so 2 MB text blobs never stall CoreText layout!
            let raw = item.text ?? ""
            let head = raw.count > 300 ? String(raw.prefix(300)) : raw
            return head
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "\r\n", with: " ↵ ")
                .replacingOccurrences(of: "\n", with: " ↵ ")
        }
    }

    private var rowSubtitle: String {
        var parts: [String] = []
        if let app = item.sourceAppName, !app.isEmpty {
            parts.append(app)
        }
        switch item.kind {
        case .image:
            if let w = item.imageWidth, let h = item.imageHeight {
                parts.append("\(w)×\(h)")
            } else {
                parts.append(L10n.tr("Image", "图片", "画像", "이미지"))
            }
        case .file:
            let n = item.filePaths?.count ?? 1
            if fileStatus == .missing {
                parts.append(L10n.tr("⚠ Missing", "⚠ 已移除", "⚠ 移動/削除", "⚠ 없음"))
            } else {
                parts.append(L10n.fileCount(n))
            }
        case .text:
            let kind = ClipContent.classify(item.text ?? "")
            if let label = kind.label {
                parts.append(label)
            } else {
                parts.append(L10n.charCount(item.charCount ?? (item.text?.count ?? 0)))
            }
        }
        parts.append(L10n.relativeTime(item.date))
        return parts.joined(separator: " · ")
    }
}

// MARK: - Right Live Preview & AI Studio Pane

private struct ClipPreviewPane: View {
    let item: ClipItem
    @ObservedObject var store: HistoryStore
    @ObservedObject var model: PopupModel
    var onRefocusSearch: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            previewActionHeader
            Divider().opacity(0.5)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    primaryContentPreview
                    aiTranslationSection
                }
                .padding(14)
            }
            Divider().opacity(0.5)
            metadataFooter
        }
    }

    // MARK: Preview Header Toolbar

    private var previewActionHeader: some View {
        HStack(spacing: 6) {
            actionPill(
                icon: "arrow.turn.down.left",
                title: L10n.tr("Paste", "粘贴", "貼付", "붙여넣기"),
                prominent: false
            ) {
                model.performActionOnSelected(.pasteDefault)
            }

            if item.kind == .file {
                actionPill(
                    icon: "folder",
                    title: L10n.tr("Reveal", "访达定位", "表示", "폴더 열기"),
                    prominent: false
                ) {
                    model.performActionOnSelected(.openOrReveal)
                }
            } else if item.kind == .text, case .url = ClipContent.classify(item.text ?? "") {
                actionPill(
                    icon: "safari",
                    title: L10n.tr("Open", "打开", "開く", "열기"),
                    prominent: false
                ) {
                    model.performActionOnSelected(.openOrReveal)
                }
            }

            actionPill(
                icon: "sparkles",
                title: L10n.tr("AI Translate", "AI 翻译", "AI 翻訳", "AI 번역"),
                prominent: true
            ) {
                let alreadyHasTr = (model.displayedTranslation(for: item)?.isEmpty == false)
                let shouldForce = alreadyHasTr && model.translationFocusActive
                model.triggerTranslation(for: item, forceReRun: shouldForce)
                onRefocusSearch()
            }

            Spacer(minLength: 4)

            Button {
                model.togglePinSelection()
                onRefocusSearch()
            } label: {
                Image(systemName: item.isPinned ? "pin.slash.fill" : "pin")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(item.isPinned ? Color.orange : Color.secondary)
                    .frame(width: 26, height: 24)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .focusable(false)
            .help(L10n.tr("Pin / Unpin (⌘P)", "置顶 / 取消置顶 (⌘P)", "ピン留め切替 (⌘P)", "고정 / 해제 (⌘P)"))

            Button {
                model.deleteSelection()
                onRefocusSearch()
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 24)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .focusable(false)
            .help(L10n.tr("Delete (⌘⇧⌫)", "删除 (⌘⇧⌫)", "削除 (⌘⇧⌫)", "삭제 (⌘⇧⌫)"))
        }
        .padding(.horizontal, 12)
        .frame(height: 38)
    }

    private func actionPill(icon: String, title: String, prominent: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4.5) {
                Image(systemName: icon)
                    .font(.system(size: 10.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
            }
            .foregroundStyle(prominent ? Color.white : Color.primary.opacity(0.85))
            .padding(.horizontal, 9)
            .padding(.vertical, 4.5)
            .background(
                RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                    .fill(prominent
                          ? AnyShapeStyle(LinearGradient(colors: [.orange, .pink], startPoint: .topLeading, endPoint: .bottomTrailing))
                          : AnyShapeStyle(Color.primary.opacity(0.065)))
            )
        }
        .buttonStyle(.plain)
        .focusable(false)
    }

    // MARK: Content Type Views

    @ViewBuilder
    private var primaryContentPreview: some View {
        switch item.kind {
        case .image:
            imagePreview
        case .file:
            filePreview
        case .text:
            let contentKind = ClipContent.classify(item.text ?? "")
            if case .color(let nsColor) = contentKind {
                colorPreview(nsColor: nsColor)
            } else {
                textPreview(contentKind: contentKind)
            }
        }
    }

    @ViewBuilder
    private var imagePreview: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let img = store.fullImage(for: item) {
                ZStack(alignment: .bottomTrailing) {
                    Image(nsImage: img)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 175)
                        .padding(6)

                    if let w = item.imageWidth, let h = item.imageHeight {
                        let sizeStr = item.byteSize.map { " · \(L10n.byteSize($0))" } ?? ""
                        Text("\(w)×\(h)\(sizeStr)")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.black.opacity(0.62)))
                            .padding(8)
                    }
                }
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.primary.opacity(0.045))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                )
            }

            // Vision OCR Card
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label(
                        L10n.tr("Vision OCR Text", "图片识别文字 (Vision OCR)", "画像内テキスト (Vision OCR)", "이미지 텍스트 (Vision OCR)"),
                        systemImage: "text.viewfinder"
                    )
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)

                    Spacer()

                    if let ocr = item.ocrText, !ocr.isEmpty {
                        Button {
                            model.copyRawStringToClipboard(
                                ocr,
                                toast: L10n.tr("✓ Copied OCR text", "✓ 已复制图中文字", "✓ OCR テキストをコピー", "✓ OCR 텍스트 복사됨")
                            )
                            onRefocusSearch()
                        } label: {
                            Text(L10n.tr("Copy OCR ⌘⌥C", "复制文字 ⌘⌥C", "OCR コピー ⌘⌥C", "OCR 복사 ⌘⌥C"))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(Color.accentColor)
                        }
                        .buttonStyle(.plain)
                        .focusable(false)
                    }
                }

                if let ocr = item.ocrText {
                    if ocr.isEmpty {
                        HStack(spacing: 8) {
                            Text(L10n.tr(
                                "No text detected by system OCR.",
                                "系统 OCR 未检测到文字，可点击下方「多模态精准识图翻译」。",
                                "システム OCR で文字が検出されませんでした。",
                                "시스템 OCR에서 텍스트가 감지되지 않았습니다."
                            ))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.tertiary)
                            Spacer()
                            Button {
                                model.triggerTranslation(for: item, forceReRun: true, useDeepVision: true)
                                onRefocusSearch()
                            } label: {
                                Text(L10n.tr("Deep Vision Translate", "多模态识图翻译", "高精度画像翻訳", "정밀 이미지 번역"))
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(.orange)
                            }
                            .buttonStyle(.plain)
                            .focusable(false)
                        }
                    } else {
                        Text(ocr)
                            .font(.system(size: 12))
                            .foregroundStyle(.primary.opacity(0.9))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text(L10n.tr("Extracting text…", "正在识别图片文字…", "文字を認識中…", "텍스트 인식 중…"))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(0.04)))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.primary.opacity(0.07), lineWidth: 1))
        }
    }

    private func colorPreview(nsColor: NSColor) -> some View {
        let formats = ClipContent.colorFormats(nsColor)
        return VStack(alignment: .leading, spacing: 10) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: nsColor))
                .frame(height: 96)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
                )

            VStack(spacing: 6) {
                colorFormatRow(label: "HEX", value: formats.hex)
                colorFormatRow(label: "RGB", value: formats.rgb)
                colorFormatRow(label: "HSL", value: formats.hsl)
            }
        }
    }

    private func colorFormatRow(label: String, value: String) -> some View {
        Button {
            model.copyRawStringToClipboard(value, toast: "✓ \(value)")
            onRefocusSearch()
        } label: {
            HStack {
                Text(label)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 38, alignment: .leading)
                Text(value)
                    .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(.primary)
                Spacer()
                Text(L10n.tr("Click to copy", "点击复制", "クリックでコピー", "클릭하여 복사"))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.045)))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.primary.opacity(0.07), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .focusable(false)
    }

    private var filePreview: some View {
        let paths = item.filePaths ?? []
        return VStack(alignment: .leading, spacing: 7) {
            ForEach(paths, id: \.self) { path in
                let exists = FileManager.default.fileExists(atPath: path)
                let url = URL(fileURLWithPath: path)
                HStack(spacing: 10) {
                    Image(nsImage: IconCache.shared.fileIcon(path: path))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 28, height: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(url.lastPathComponent)
                            .font(.system(size: 12.5, weight: .semibold))
                            .lineLimit(1)
                        Text(url.deletingLastPathComponent().path)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Text(exists
                         ? L10n.tr("Available", "可用", "利用可能", "사용 가능")
                         : L10n.tr("Moved/Deleted", "已移动/删除", "移動/削除", "이동/삭제됨"))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(exists ? Color.green : Color.orange)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(Capsule().fill((exists ? Color.green : Color.orange).opacity(0.14)))
                }
                .padding(9)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(0.045)))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.primary.opacity(0.07), lineWidth: 1))
            }
        }
    }

    private func textPreview(contentKind: ClipContent) -> some View {
        let raw = item.text ?? ""
        let suffix = L10n.tr("\n\n… [Truncated in preview]", "\n\n… [预览已截断，粘贴时保留完整全文]", "\n\n… [プレビュー省略・貼り付け時は全文維持]", "\n\n… [미리보기 생략됨]")
        let previewCap = raw.count > 24_000 ? String(raw.prefix(24_000)) + suffix : raw
        return Text(previewCap)
            .font(contentKind.isCodeOrMultiline
                  ? .system(size: 12, design: .monospaced)
                  : .system(size: 13))
            .foregroundStyle(.primary)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(11)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.042)))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.primary.opacity(0.07), lineWidth: 1))
    }

    // MARK: AI Translation Card

    @ViewBuilder
    private var aiTranslationSection: some View {
        let isThisTranslating = model.isTranslating && model.translatingItemID == item.id
        let translation = model.displayedTranslation(for: item)
        let err = (model.translatingItemID == item.id) ? model.translationError : nil

        if isThisTranslating || (translation != nil && !translation!.isEmpty) || err != nil {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(.orange)
                    Text(L10n.tr("AI Translation", "AI 智能翻译", "AI 翻訳", "AI 번역"))
                        .font(.system(size: 11.5, weight: .bold))

                    let badge = (model.translatingItemID == item.id && !model.activeProviderBadge.isEmpty)
                        ? model.activeProviderBadge
                        : (item.translatedProvider ?? Settings.shared.aiProvider.shortBadge)
                    Text("⚡ \(badge)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.orange.opacity(0.14)))

                    Spacer(minLength: 4)

                    // Target Language Selector Menu
                    Menu {
                        ForEach(TranslationTargetLang.allCases) { lang in
                            Button {
                                model.targetLang = lang
                                model.triggerTranslation(for: item, forceReRun: true)
                                onRefocusSearch()
                            } label: {
                                if model.targetLang == lang {
                                    Text("✓ \(lang.displayName)")
                                } else {
                                    Text(lang.displayName)
                                }
                            }
                        }
                    } label: {
                        Text("→ \(model.targetLang.shortBadge)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.07)))
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }

                if isThisTranslating && (translation == nil || translation!.isEmpty) {
                    HStack(spacing: 7) {
                        ProgressView().controlSize(.small)
                        Text(L10n.tr(
                            "Translating with local AI agent…",
                            "正在使用本地智能体流式翻译…",
                            "ローカル AI エージェントで翻訳中…",
                            "로컬 AI 에이전트로 번역 중…"
                        ))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        Spacer()
                        Button(L10n.tr("Stop", "停止", "停止", "중지")) {
                            model.stopTranslation()
                            onRefocusSearch()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.orange)
                    }
                } else if let err {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(err)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.red)
                        HStack(spacing: 10) {
                            Button(L10n.tr("Retry", "重试", "再試行", "재시도")) {
                                model.triggerTranslation(for: item, forceReRun: true)
                                onRefocusSearch()
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.accentColor)

                            Button(L10n.tr("Configure AI Agent…", "配置本地智能体…", "AI エージェント設定…", "AI 에이전트 설정…")) {
                                model.onOpenPreferences?()
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                        }
                    }
                } else if let tr = translation, !tr.isEmpty {
                    Text(tr)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.primary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if !isThisTranslating {
                        let pasteKeyHint = model.translationFocusActive ? "↩" : "⌘↩"
                        let copyLabel = model.translationFocusActive
                            ? L10n.tr("Copy ⌘C", "复制译文 ⌘C", "コピー ⌘C", "복사 ⌘C")
                            : L10n.tr("Copy", "复制译文", "コピー", "복사")
                        HStack(spacing: 8) {
                            Button {
                                model.onAction?(item, .pasteTranslatedText(tr))
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.turn.down.left")
                                        .font(.system(size: 10, weight: .bold))
                                    Text(L10n.tr("Paste Translation \(pasteKeyHint)", "粘贴译文 \(pasteKeyHint)", "翻訳を貼り付け \(pasteKeyHint)", "번역 붙여넣기 \(pasteKeyHint)"))
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4.5)
                                .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                            }
                            .buttonStyle(.plain)
                            .focusable(false)

                            Button {
                                model.copyRawStringToClipboard(
                                    tr,
                                    toast: L10n.tr("✓ Copied translation", "✓ 已复制译文", "✓ 翻訳をコピーしました", "✓ 번역 복사됨")
                                )
                                onRefocusSearch()
                            } label: {
                                Text(copyLabel)
                                    .font(.system(size: 11, weight: .medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4.5)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.07)))
                            }
                            .buttonStyle(.plain)
                            .focusable(false)

                            if item.kind == .image {
                                Button {
                                    model.triggerTranslation(for: item, forceReRun: true, useDeepVision: true)
                                    onRefocusSearch()
                                } label: {
                                    Text(L10n.tr("Deep Vision", "精准识图重译", "高精度再翻訳", "정밀 재번역"))
                                        .font(.system(size: 10.5, weight: .medium))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .focusable(false)
                            }
                            Spacer()
                        }
                        .padding(.top, 2)
                    }
                }
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.orange.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.orange.opacity(0.24), lineWidth: 1)
            )
        }
    }

    // MARK: Compact Metadata Grid

    private var metadataFooter: some View {
        HStack(spacing: 12) {
            if let app = item.sourceAppName, !app.isEmpty {
                HStack(spacing: 4) {
                    if let ic = IconCache.shared.appIcon(bundleID: item.sourceAppBundleID) {
                        Image(nsImage: ic).resizable().scaledToFit().frame(width: 12, height: 12)
                    }
                    Text(app).lineLimit(1)
                }
            }
            Text(L10n.timestamp(item.date))
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(metricsSummary)
                .lineLimit(1)
        }
        .font(.system(size: 10.5))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .frame(height: 30)
    }

    private var metricsSummary: String {
        switch item.kind {
        case .text:
            let c = L10n.charCount(item.charCount ?? (item.text?.count ?? 0))
            let w = L10n.wordCount(item.wordCount ?? 0)
            let l = L10n.lineCount(item.lineCount ?? 1)
            return "\(c) · \(w) · \(l)"
        case .image:
            var parts: [String] = []
            if let w = item.imageWidth, let h = item.imageHeight { parts.append("\(w)×\(h) px") }
            if let b = item.byteSize { parts.append(L10n.byteSize(b)) }
            return parts.joined(separator: " · ")
        case .file:
            var parts = [L10n.fileCount(item.filePaths?.count ?? 1)]
            if let b = item.byteSize, b > 0 { parts.append(L10n.byteSize(b)) }
            return parts.joined(separator: " · ")
        }
    }
}

// MARK: - 5-Tab Preferences View (560 × 450)

struct PreferencesView: View {
    @ObservedObject var settings = Settings.shared
    @ObservedObject var store: HistoryStore
    @ObservedObject var monitor: ClipboardMonitor
    var onCheckUpdates: (() -> Void)?

    @State private var detected = DetectedAgents()
    @State private var testStatus: String? = nil
    @State private var isTestingAI = false
    @State private var hasAX = Paster.hasAccessibility()

    var body: some View {
        TabView {
            generalTab
                .tabItem { Label(L10n.tr("General", "通用", "一般", "일반"), systemImage: "gearshape") }

            shortcutsTab
                .tabItem { Label(L10n.tr("Shortcuts", "快捷键", "ショートカット", "단축키"), systemImage: "command") }

            aiTranslationTab
                .tabItem { Label(L10n.tr("AI Translation", "AI 翻译", "AI 翻訳", "AI 번역"), systemImage: "sparkles") }

            privacyTab
                .tabItem { Label(L10n.tr("Privacy", "隐私", "プライバシー", "개인정보"), systemImage: "hand.raised.fill") }

            aboutTab
                .tabItem { Label(L10n.tr("About", "关于", "情報", "정보"), systemImage: "info.circle") }
        }
        .frame(width: 560, height: 450)
        .environment(\.locale, settings.language.locale)
        .onAppear {
            hasAX = Paster.hasAccessibility()
            refreshAgents()
        }
    }

    // MARK: Tab 1 — General

    private var generalTab: some View {
        Form {
            Section(L10n.tr("Language & Appearance", "界面语言", "表示言語", "인터페이스 언어")) {
                Picker(L10n.tr("Interface language", "显示语言", "言語", "표시 언어"), selection: $settings.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
            }

            Section(L10n.tr("Clipboard Behavior", "剪贴板行为", "動作設定", "클립보드 동작")) {
                Toggle(L10n.tr("Paste automatically into active app", "选中后自动回贴到当前应用", "選択時に元のアプリへ自動貼り付け", "선택 시 활성 앱에 자동 붙여넣기"),
                       isOn: $settings.autoPaste)

                LabeledContent(L10n.tr("Accessibility permission", "辅助功能权限", "アクセシビリティ権限", "손쉬운 사용 권한")) {
                    if hasAX {
                        Text(L10n.tr("● Authorized", "● 已授权", "● 許可済み", "● 허용됨"))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.green)
                    } else {
                        Button(L10n.tr("Grant Permission…", "前往授权…", "権限を許可…", "권한 허용…")) {
                            Paster.requestAccessibility()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                hasAX = Paster.hasAccessibility()
                            }
                        }
                    }
                }

                Toggle(L10n.tr("Paste plain text by default (strip rich formatting)", "默认纯文本粘贴（自动去除富文本格式）", "既定でプレーンテキストとして貼り付け", "기본으로 서식 없는 텍스트 붙여넣기"),
                       isOn: $settings.pastePlainByDefault)

                Stepper(value: $settings.maxHistory, in: 20...1000, step: 20) {
                    Text(L10n.tr(
                        "Keep \(settings.maxHistory) unpinned items (pinned items never expire)",
                        "保留最近 \(settings.maxHistory) 条未置顶记录（置顶收藏永久保留）",
                        "ピン留め以外を最大 \(settings.maxHistory) 件保存",
                        "고정되지 않은 항목 최대 \(settings.maxHistory)개 보관"
                    ))
                }
            }

            Section(L10n.tr("System", "系统", "システム", "시스템")) {
                Toggle(L10n.tr("Launch FastCut at login", "开机自动启动 FastCut", "ログイン時に起動", "로그인 시 자동 실행"),
                       isOn: $settings.launchAtLogin)
                HStack {
                    Toggle(L10n.tr("Automatically check for updates", "自动检查版本更新", "アップデートを自動確認", "자동으로 업데이트 확인"),
                           isOn: $settings.checkForUpdates)
                    Spacer()
                    Button(L10n.tr("Check Now…", "立即检查…", "今すぐ確認…", "지금 확인…")) {
                        onCheckUpdates?()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Tab 2 — Shortcuts

    private var shortcutsTab: some View {
        Form {
            Section(L10n.tr("Global Shortcuts", "全局快捷键", "グローバルショートカット", "전역 단축키")) {
                LabeledContent(L10n.tr("Show clipboard history", "唤起剪贴板历史", "履歴ポップアップを表示", "클립보드 기록 열기")) {
                    HStack(spacing: 8) {
                        ShortcutRecorder(keyCode: settings.hotKeyCode, modifiers: settings.hotKeyModifiers) { kc, mods in
                            settings.applyHotKey(code: kc, modifiers: mods)
                        }
                        .frame(width: 140, height: 26)
                        Button(L10n.tr("Reset", "重置", "リセット", "초기화")) {
                            settings.resetHotKey()
                        }
                    }
                }

                Toggle(L10n.tr("Enable global Screenshot Translate shortcut", "启用全局「截图识字翻译」快捷键", "スクリーンショット翻訳ホットキーを有効化", "전역 스크린샷 번역 단축키 사용"),
                       isOn: $settings.screenshotHotKeyEnabled)

                if settings.screenshotHotKeyEnabled {
                    LabeledContent(L10n.tr("Screenshot Translate", "截图识字翻译", "スクリーンショット翻訳", "스크린샷 번역")) {
                        HStack(spacing: 8) {
                            ShortcutRecorder(
                                keyCode: settings.screenshotHotKeyCode,
                                modifiers: settings.screenshotHotKeyModifiers
                            ) { kc, mods in
                                settings.applyScreenshotHotKey(code: kc, modifiers: mods, enabled: true)
                            }
                            .frame(width: 140, height: 26)
                            Button(L10n.tr("Reset", "重置", "リセット", "초기화")) {
                                settings.resetScreenshotHotKey()
                            }
                        }
                    }
                }
            }

            Section(L10n.tr("Popup Keyboard Cheat-Sheet", "弹窗内快捷操作一览", "ポップアップ内ショートカット", "팝업 단축키 안내")) {
                shortcutGuideRow("↩ / ⇧↩ / ⌥↩", L10n.tr("Paste / Plain (or Path/OCR) / Copy only", "粘贴 / 纯文本(或路径·OCR) / 仅复制", "貼付 / プレーン(パス·OCR) / コピーのみ", "붙여넣기 / 순수 텍스트(경로·OCR) / 복사만"))
                shortcutGuideRow("⌘1 – ⌘9", L10n.tr("Instant paste 1st–9th item", "直接快贴第 1–9 条记录", "1〜9番目を即座に貼り付け", "1~9번째 항목 즉시 붙여넣기"))
                shortcutGuideRow("⇥ / ⇧⇥", L10n.tr("Switch category filter", "快速切换顶部分类筛选标签", "カテゴリフィルター切替", "카테고리 필터 전환"))
                shortcutGuideRow("⌘T / ⌘⇧L", L10n.tr("AI Translate / Switch target language", "调用本地 AI 翻译 / 切换目标语言", "AI 翻訳 / 翻訳先言語の切替", "AI 번역 / 대상 언어 변경"))
                shortcutGuideRow("⌘P / ⌘O / ⌘⇧⌫", L10n.tr("Pin / Open or Reveal / Delete item", "置顶收藏 / 打开或访达定位 / 删除", "ピン留め / 開く / 削除", "고정 / 열기 / 삭제"))
            }
        }
        .formStyle(.grouped)
    }

    private func shortcutGuideRow(_ keys: String, _ desc: String) -> some View {
        HStack {
            Text(keys)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(.primary)
            Spacer()
            Text(desc)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Tab 3 — AI Translation

    private var aiTranslationTab: some View {
        Form {
            Section(L10n.tr("Local AI Agent Engine", "本地智能体引擎（复用本机 CLI 额度）", "ローカル AI エージェント設定", "로컬 AI 에이전트 엔진")) {
                Picker(L10n.tr("AI Provider", "首选智能体", "使用エージェント", "AI 제공자"), selection: $settings.aiProvider) {
                    ForEach(AIAgentProviderPref.allCases) { p in
                        Text(p.displayName).tag(p)
                    }
                }

                Picker(L10n.tr("Default target language", "默认翻译目标语言", "既定の翻訳先言語", "기본 번역 언어"), selection: $settings.defaultTargetLang) {
                    ForEach(TranslationTargetLang.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }

                if settings.aiProvider == .ollama {
                    TextField(L10n.tr("Ollama model (blank = auto)", "Ollama 模型名（留空自动选择）", "Ollama モデル名（空欄で自動）", "Ollama 모델명 (비워두면 자동)"),
                              text: $settings.ollamaModel)
                }

                Toggle(L10n.tr("Save translated screenshots into clipboard history", "将截图翻译的图片保存到剪贴板历史", "翻訳したスクショを履歴に保存", "번역한 스크린샷을 클립보드 기록에 저장"),
                       isOn: $settings.saveScreenshotsToHistory)
            }

            Section(L10n.tr("Detected Local Agents", "本机已检测到的智能体状态", "検出されたローカルエージェント", "감지된 로컬 에이전트")) {
                agentStatusRow("Antigravity CLI (agy)", path: detected.agyPath, primary: true)
                agentStatusRow("Claude Code (claude)", path: detected.claudePath, primary: false)
                agentStatusRow("Codex CLI (codex)", path: detected.codexPath, primary: false)
                agentStatusRow(
                    "Ollama (127.0.0.1:11434)",
                    path: detected.ollamaAvailable ? (detected.ollamaModels.joined(separator: ", ")) : nil,
                    primary: false
                )

                HStack {
                    Button(L10n.tr("Re-detect Agents", "重新扫描", "再検出", "다시 감지")) {
                        AgentResolver.shared.probeLoginShellAsync {
                            refreshAgents()
                        }
                    }

                    Button(isTestingAI
                           ? L10n.tr("Testing…", "测试中…", "テスト中…", "테스트 중…")
                           : L10n.tr("Test Translation", "测试 AI 翻译", "翻訳テスト", "번역 테스트")) {
                        runQuickAITest()
                    }
                    .disabled(isTestingAI)

                    Spacer()
                    if let status = testStatus {
                        Text(status)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func agentStatusRow(_ title: String, path: String?, primary: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title).font(.system(size: 12.5, weight: .medium))
                    if primary {
                        Text(L10n.tr("Recommended", "推荐", "推奨", "권장"))
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.orange.opacity(0.15)))
                    }
                }
                if let p = path {
                    Text(p)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            Text(path != nil
                 ? L10n.tr("✓ Ready", "✓ 已就绪", "✓ 利用可能", "✓ 준비됨")
                 : L10n.tr("Not found", "未安装", "未検出", "미설치"))
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(path != nil ? Color.green : Color.secondary)
        }
    }

    private func refreshAgents() {
        AgentResolver.shared.detectAll { info in
            self.detected = info
        }
    }

    private func runQuickAITest() {
        isTestingAI = true
        testStatus = nil
        let start = Date()
        AITranslator.shared.translateText(
            "Lightning fast clipboard",
            target: .zhHans,
            onProviderResolved: { badge, _ in
                self.testStatus = "\(badge)…"
            },
            onStreamUpdate: { _ in },
            completion: { res in
                self.isTestingAI = false
                let elapsed = String(format: "%.1fs", Date().timeIntervalSince(start))
                switch res {
                case .success(let out):
                    self.testStatus = "✓ \(out.translatedText) (\(out.providerBadge), \(elapsed))"
                case .failure(let err):
                    self.testStatus = "✗ \(err.localizedDescription)"
                }
            }
        )
    }

    // MARK: Tab 4 — Privacy

    private var privacyTab: some View {
        Form {
            Section(L10n.tr("Recording Control", "剪贴板监听控制", "記録コントロール", "기록 제어")) {
                HStack {
                    Text(monitor.isPaused
                         ? L10n.tr("Status: Monitoring Paused", "当前状态：已暂停记录", "状態：一時停止中", "상태: 일시정지됨")
                         : L10n.tr("Status: Active", "当前状态：正常记录中", "状態：記録中", "상태: 기록 중"))
                        .foregroundStyle(monitor.isPaused ? .orange : .primary)
                    Spacer()
                    if monitor.isPaused {
                        Button(L10n.tr("Resume Now", "立即恢复记录", "再開する", "지금 재개")) {
                            monitor.resume()
                        }
                    } else {
                        Button(L10n.tr("Pause for 15m", "暂停 15 分钟", "15分間停止", "15분 일시정지")) {
                            monitor.pause(for: .minutes(15))
                        }
                    }
                }

                Toggle(L10n.tr("Ignore passwords & confidential items (1Password, Keychain, etc.)",
                               "自动忽略密码管理器标记的敏感与临时内容",
                               "パスワード管理アプリの機密項目を自動無視",
                               "비밀번호 관리자의 민감 항목 자동 무시"),
                       isOn: $settings.ignoreConfidential)
            }

            Section(L10n.tr("Excluded Applications", "忽略的应用列表（复制时不记录）", "除外するアプリ", "제외할 앱 목록")) {
                ForEach(settings.excludedBundleIDs, id: \.self) { bid in
                    HStack(spacing: 8) {
                        if let icon = IconCache.shared.appIcon(bundleID: bid) {
                            Image(nsImage: icon).resizable().scaledToFit().frame(width: 16, height: 16)
                        } else {
                            Image(systemName: "app.dashed").frame(width: 16, height: 16).foregroundStyle(.secondary)
                        }
                        Text(appDisplayName(for: bid))
                            .font(.system(size: 12.5))
                        Text("(\(bid))")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Spacer()
                        Button {
                            settings.removeExcludedApp(bid)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack {
                    Button(L10n.tr("+ Add Application…", "+ 添加忽略应用…", "+ アプリを追加…", "+ 앱 추가…")) {
                        chooseExcludedApplication()
                    }
                    Spacer()
                    Button(L10n.tr("Clear Unpinned History", "清空未置顶历史", "ピン以外を消去", "미고정 기록 지우기"), role: .destructive) {
                        store.clearUnpinned()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func appDisplayName(for bundleID: String) -> String {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            return FileManager.default.displayName(atPath: url.path)
                .replacingOccurrences(of: ".app", with: "")
        }
        return bundleID.components(separatedBy: ".").last ?? bundleID
    }

    private func chooseExcludedApplication() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        if panel.runModal() == .OK {
            for url in panel.urls {
                if let bid = Bundle(url: url)?.bundleIdentifier {
                    settings.addExcludedApp(bid)
                }
            }
        }
    }

    // MARK: Tab 5 — About

    private var aboutTab: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .scaledToFit()
                .frame(width: 78, height: 78)

            Text("FastCut")
                .font(.system(size: 22, weight: .bold))

            Text("v\(UpdateChecker.shared.currentVersion) · MIT License")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.secondary)

            Text(L10n.tr(
                "A lightning-fast native clipboard manager for macOS — with split-pane live preview, Vision OCR, and local AI screenshot translation.",
                "原生、轻量的 macOS 剪贴板工作台 —— 双栏实时预览、图片 Vision OCR 搜字、本地智能体 AI 截图翻译，零第三方依赖。",
                "分割プレビュー・Vision OCR・ローカル AI スクリーンショット翻訳を備えた軽量ネイティブ macOS クリップボード。",
                "분할 미리보기, Vision OCR 및 로컬 AI 스크린샷 번역을 갖춘 초경량 네이티브 macOS 클립보드 매니저."
            ))
            .font(.system(size: 12.5))
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 48)

            HStack(spacing: 14) {
                Button(L10n.tr("Official Website", "访问官网", "公式サイト", "공식 웹사이트")) {
                    if let u = URL(string: "https://7757.github.io/FastCut/") { URLOpener.open(u) }
                }
                Button("GitHub") {
                    if let u = URL(string: "https://github.com/7757/FastCut") { URLOpener.open(u) }
                }
                Button(L10n.tr("About Creator", "关于作者 · musk", "作者について", "만든 사람")) {
                    if let u = URL(string: "https://yi.fandcode.com/") { URLOpener.open(u) }
                }
            }
            .padding(.top, 4)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Shortcut Recorder Button

struct ShortcutRecorder: NSViewRepresentable {
    var keyCode: UInt32
    var modifiers: UInt32
    var onCommit: (UInt32, UInt32) -> Void

    func makeNSView(context: Context) -> RecorderButton {
        let b = RecorderButton()
        b.onRecord = { kc, mods in onCommit(kc, mods) }
        b.refresh(keyCode: keyCode, modifiers: modifiers)
        return b
    }

    func updateNSView(_ nsView: RecorderButton, context: Context) {
        nsView.refresh(keyCode: keyCode, modifiers: modifiers)
    }
}

final class RecorderButton: NSButton {
    var onRecord: ((UInt32, UInt32) -> Void)?
    private var recording = false
    private var monitor: Any?
    private var resignObserver: Any?
    private var curKeyCode: UInt32 = 0
    private var curModifiers: UInt32 = 0

    override init(frame frameRect: NSRect) { super.init(frame: frameRect); setup() }
    required init?(coder: NSCoder) { super.init(coder: coder); setup() }

    deinit {
        if let m = monitor { NSEvent.removeMonitor(m) }
        if let o = resignObserver { NotificationCenter.default.removeObserver(o) }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { endRecording() }
    }

    private func setup() {
        bezelStyle = .rounded
        setButtonType(.momentaryPushIn)
        target = self
        action = #selector(beginRecording)
    }

    func refresh(keyCode: UInt32, modifiers: UInt32) {
        curKeyCode = keyCode
        curModifiers = modifiers
        if !recording {
            title = ShortcutFormatter.string(keyCode: keyCode, modifiers: modifiers)
        }
    }

    @objc private func beginRecording() {
        guard !recording else { return }
        recording = true
        title = L10n.tr("Type shortcut…", "请按下快捷键…", "キーを入力…", "단축키 입력…")
        if let win = window {
            resignObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didResignKeyNotification,
                object: win,
                queue: .main
            ) { [weak self] _ in
                self?.endRecording()
            }
        }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self else { return event }
            guard self.window?.isKeyWindow == true else {
                self.endRecording()
                return event
            }
            guard event.type == .keyDown else { return nil }
            if event.keyCode == 53 { self.endRecording(); return nil } // Esc cancels
            let mods = carbonModifiers(from: event.modifierFlags)
            if mods == 0 { NSSound.beep(); return nil }
            self.curKeyCode = UInt32(event.keyCode)
            self.curModifiers = mods
            self.onRecord?(self.curKeyCode, self.curModifiers)
            self.endRecording()
            return nil
        }
    }

    private func endRecording() {
        recording = false
        if let m = monitor { NSEvent.removeMonitor(m); monitor = nil }
        if let o = resignObserver { NotificationCenter.default.removeObserver(o); resignObserver = nil }
        title = ShortcutFormatter.string(keyCode: curKeyCode, modifiers: curModifiers)
    }
}

// MARK: - Preferences Window Controller

final class PreferencesWindowController {
    private var window: NSWindow?
    private let store: HistoryStore
    private let monitor: ClipboardMonitor
    var onCheckUpdates: (() -> Void)?

    init(store: HistoryStore, monitor: ClipboardMonitor) {
        self.store = store
        self.monitor = monitor
        NotificationCenter.default.addObserver(forName: .fcLanguageChanged, object: nil, queue: .main) { [weak self] _ in
            self?.window?.title = Self.localizedWindowTitle
        }
    }

    private static var localizedWindowTitle: String {
        L10n.tr("FastCut Preferences", "FastCut 偏好设置", "FastCut 設定", "FastCut 환경설정")
    }

    func show() {
        if window == nil {
            let view = PreferencesView(store: store, monitor: monitor, onCheckUpdates: { [weak self] in
                self?.onCheckUpdates?()
            })
            let host = NSHostingController(rootView: view)
            let win = NSWindow(contentViewController: host)
            win.title = Self.localizedWindowTitle
            win.styleMask = [.titled, .closable]
            win.isReleasedWhenClosed = false
            win.center()
            window = win
        }
        window?.title = Self.localizedWindowTitle
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
