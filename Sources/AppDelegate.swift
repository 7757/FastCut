import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var store: HistoryStore!
    private var monitor: ClipboardMonitor!
    private var popup: PopupController!
    private var historyHotKey: HotKeyManager!
    private var screenshotHotKey: HotKeyManager!
    private var prefs: PreferencesWindowController!
    private var statusItem: NSStatusItem!

    private var lastGoodCode: UInt32 = 0
    private var lastGoodModifiers: UInt32 = 0
    private var lastGoodShotCode: UInt32 = 0
    private var lastGoodShotModifiers: UInt32 = 0
    private var didPromptAccessibility = false

    private var updateVersion: String?
    private var updateURL: String?
    private var updateTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        store = HistoryStore()
        monitor = ClipboardMonitor(store: store)
        monitor.onStatusChange = { [weak self] in self?.refreshStatusIcon() }
        monitor.start()

        popup = PopupController(store: store, monitor: monitor)
        popup.onAction = { [weak self] item, action in
            self?.performAction(item: item, action: action)
        }
        popup.onRequestScreenshotTranslate = { [weak self] in
            self?.startScreenshotTranslate()
        }
        popup.onOpenPreferences = { [weak self] in
            self?.openPreferences()
        }

        prefs = PreferencesWindowController(store: store, monitor: monitor)
        prefs.onCheckUpdates = { [weak self] in
            self?.checkForUpdates(userInitiated: true)
        }

        historyHotKey = HotKeyManager(id: 1)
        historyHotKey.action = { [weak self] in self?.popup.toggle() }
        registerHistoryHotKey()

        screenshotHotKey = HotKeyManager(id: 2)
        screenshotHotKey.action = { [weak self] in self?.startScreenshotTranslate() }
        registerScreenshotHotKey()

        setupStatusItem()

        NotificationCenter.default.addObserver(forName: .fcHotKeyChanged, object: nil, queue: .main) { [weak self] _ in
            self?.registerHistoryHotKey()
        }
        NotificationCenter.default.addObserver(forName: .fcScreenshotHotKeyChanged, object: nil, queue: .main) { [weak self] _ in
            self?.registerScreenshotHotKey()
        }
        NotificationCenter.default.addObserver(forName: .fcMaxHistoryChanged, object: nil, queue: .main) { [weak self] _ in
            self?.store.trim()
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.willPowerOffNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.store.flushIfNeeded()
        }

        if Settings.shared.launchAtLogin { LoginItem.set(true) }

        // Lazily pre-warm local AI stream-json worker in the background (0 tokens consumed)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            AITranslator.shared.prewarm()
        }

        if Settings.shared.checkForUpdates {
            checkForUpdates(userInitiated: false)
            let t = Timer(timeInterval: 6 * 3600, repeats: true) { [weak self] _ in
                guard Settings.shared.checkForUpdates else { return }
                self?.checkForUpdates(userInitiated: false)
            }
            RunLoop.main.add(t, forMode: .common)
            updateTimer = t
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        popup?.cleanupEphemeralScreenshotIfNeeded()
        AITranslator.shared.shutdown()
        store.flushIfNeeded()
    }

    // MARK: - Hotkeys

    private func registerHistoryHotKey() {
        let code = Settings.shared.hotKeyCode
        let mods = Settings.shared.hotKeyModifiers
        if historyHotKey.register(keyCode: code, modifiers: mods) {
            lastGoodCode = code
            lastGoodModifiers = mods
        } else {
            showShortcutUnavailableAlert()
            if lastGoodCode != 0 {
                Settings.shared.applyHotKey(code: lastGoodCode, modifiers: lastGoodModifiers)
            }
        }
    }

    private func registerScreenshotHotKey() {
        guard Settings.shared.screenshotHotKeyEnabled else {
            screenshotHotKey.unregister()
            return
        }
        let code = Settings.shared.screenshotHotKeyCode
        let mods = Settings.shared.screenshotHotKeyModifiers
        if screenshotHotKey.register(keyCode: code, modifiers: mods) {
            lastGoodShotCode = code
            lastGoodShotModifiers = mods
        } else {
            if lastGoodShotCode != 0 {
                showShortcutUnavailableAlert()
                Settings.shared.applyScreenshotHotKey(code: lastGoodShotCode, modifiers: lastGoodShotModifiers)
            } else {
                NSLog("FastCut: default screenshot shortcut already claimed; disabling until user picks another")
                Settings.shared.screenshotHotKeyEnabled = false
            }
        }
    }

    private func showShortcutUnavailableAlert() {
        NSSound.beep()
        let alert = NSAlert()
        alert.messageText = L10n.tr(
            "That shortcut isn’t available",
            "该快捷键暂不可用",
            "このショートカットは使用できません",
            "이 단축키를 사용할 수 없습니다"
        )
        alert.informativeText = L10n.tr(
            "It may already be in use by another app. Reverting to the previous shortcut.",
            "可能已被其他应用占用，已自动恢复为先前的快捷键。",
            "他のアプリで使用されている可能性があります。前の設定に戻します。",
            "다른 앱에서 이미 사용 중일 수 있습니다. 이전 단축키로 복원합니다."
        )
        alert.runModal()
    }

    // MARK: - Screenshot Translate Flow

    @objc private func startScreenshotTranslate() {
        let targetApp: NSRunningApplication?
        if popup.isVisible {
            targetApp = popup.previousApp
            popup.hide()
        } else if NSWorkspace.shared.frontmostApplication?.bundleIdentifier != Bundle.main.bundleIdentifier {
            targetApp = NSWorkspace.shared.frontmostApplication
        } else {
            targetApp = popup.previousApp
        }

        // Small 60ms delay if popup just closed so window shadow is completely gone before crosshair starts
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
            ScreenshotCapture.shared.captureInteractive { [weak self] pngData in
                guard let self, let pngData else { return }
                let meta = CopyMetadata(
                    sourceAppBundleID: "com.fastcut.screenshot",
                    sourceAppName: L10n.tr("Screenshot", "截图翻译", "スクリーンショット", "스크린샷")
                )
                let hash = "i:" + sha256Hex(pngData)
                let alreadyExisted = self.store.items.contains(where: { $0.contentHash == hash })
                let isEphemeral = !Settings.shared.saveScreenshotsToHistory && !alreadyExisted
                guard let item = self.store.addImage(pngData: pngData, metadata: meta, runAutoOCR: false) else { return }
                self.popup.show(
                    preservingPreviousApp: targetApp,
                    initialItem: item,
                    autoTranslate: true,
                    ephemeralScreenshot: isEphemeral
                )
            }
        }
    }

    // MARK: - Status Bar Menu

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        refreshStatusIcon()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    private func refreshStatusIcon() {
        guard let button = statusItem?.button else { return }
        let symbol = (monitor?.isPaused == true) ? "bolt.slash.fill" : "bolt.fill"
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "FastCut")
        image?.isTemplate = true
        button.image = image
        if updateVersion != nil {
            button.attributedTitle = NSAttributedString(string: " ●", attributes: [
                .foregroundColor: NSColor.systemOrange,
                .font: NSFont.systemFont(ofSize: 9),
            ])
        } else {
            button.title = ""
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if let v = updateVersion {
            let label = L10n.tr(
                "⬆︎  Update v\(v) Available — Click to Download",
                "⬆︎  发现新版本 v\(v)，点击更新",
                "⬆︎  新バージョン v\(v) が利用可能",
                "⬆︎  새 버전 v\(v) 업데이트 가능"
            )
            let up = NSMenuItem(title: label, action: #selector(openUpdatePage), keyEquivalent: "")
            up.target = self
            up.attributedTitle = NSAttributedString(string: label, attributes: [
                .foregroundColor: NSColor.systemOrange,
                .font: NSFont.boldSystemFont(ofSize: NSFont.systemFontSize),
            ])
            menu.addItem(up)
            menu.addItem(.separator())
        }

        let histShortcut = ShortcutFormatter.string(
            keyCode: Settings.shared.hotKeyCode,
            modifiers: Settings.shared.hotKeyModifiers
        )
        let show = NSMenuItem(title: "\(L10n.showHistoryMenu)  (\(histShortcut))",
                              action: #selector(togglePopup), keyEquivalent: "")
        show.target = self
        menu.addItem(show)

        let shotLabel: String
        if Settings.shared.screenshotHotKeyEnabled {
            let shotShortcut = ShortcutFormatter.string(
                keyCode: Settings.shared.screenshotHotKeyCode,
                modifiers: Settings.shared.screenshotHotKeyModifiers
            )
            shotLabel = "\(L10n.screenshotTranslateMenu)  (\(shotShortcut))"
        } else {
            shotLabel = L10n.screenshotTranslateMenu
        }
        let shotItem = NSMenuItem(title: shotLabel, action: #selector(startScreenshotTranslate), keyEquivalent: "")
        shotItem.target = self
        menu.addItem(shotItem)

        // Pause / Resume Recording
        if monitor.isPaused {
            let resumeItem = NSMenuItem(
                title: L10n.tr("Resume Clipboard Recording", "恢复剪贴板记录", "クリップボード記録を再開", "클립보드 기록 재개"),
                action: #selector(resumeMonitoring),
                keyEquivalent: ""
            )
            resumeItem.target = self
            menu.addItem(resumeItem)
        } else {
            let pauseRoot = NSMenuItem(
                title: L10n.tr("Pause Recording", "暂停记录剪贴板", "記録を一時停止", "기록 일시정지"),
                action: nil,
                keyEquivalent: ""
            )
            let sub = NSMenu()
            let p5 = NSMenuItem(title: L10n.tr("For 5 Minutes", "暂停 5 分钟", "5 分間", "5분 동안"), action: #selector(pause5m), keyEquivalent: "")
            let p15 = NSMenuItem(title: L10n.tr("For 15 Minutes", "暂停 15 分钟", "15 分間", "15분 동안"), action: #selector(pause15m), keyEquivalent: "")
            let p60 = NSMenuItem(title: L10n.tr("For 1 Hour", "暂停 1 小时", "1 時間", "1시간 동안"), action: #selector(pause60m), keyEquivalent: "")
            let pInf = NSMenuItem(title: L10n.tr("Until Manually Resumed", "一直暂停（直到手动恢复）", "手動で再開するまで", "직접 재개할 때까지"), action: #selector(pauseIndefinitely), keyEquivalent: "")
            for it in [p5, p15, p60, pInf] { it.target = self; sub.addItem(it) }
            pauseRoot.submenu = sub
            menu.addItem(pauseRoot)
        }

        menu.addItem(.separator())

        let recents = Array(store.items.prefix(8))
        if recents.isEmpty {
            let empty = NSMenuItem(title: L10n.emptyClipboard, action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        } else {
            for (i, item) in recents.enumerated() {
                let prefix = item.isPinned ? "📌 " : ""
                let mi = NSMenuItem(title: prefix + menuTitle(for: item),
                                    action: #selector(copyRecent(_:)), keyEquivalent: "")
                mi.target = self
                mi.tag = i
                if item.kind == .image, let thumb = store.thumbnail(for: item) {
                    let icon = (thumb.copy() as? NSImage) ?? thumb
                    icon.size = NSSize(width: 20, height: 16)
                    mi.image = icon
                }
                menu.addItem(mi)
            }
        }

        menu.addItem(.separator())

        if !Paster.hasAccessibility() {
            let ax = NSMenuItem(title: L10n.enableAccessibilityMenu,
                                action: #selector(enableAccessibility), keyEquivalent: "")
            ax.target = self
            menu.addItem(ax)
        }

        let clearUnpinned = NSMenuItem(title: L10n.clearHistoryMenu,
                                       action: #selector(clearUnpinnedHistory), keyEquivalent: "")
        clearUnpinned.target = self
        menu.addItem(clearUnpinned)

        let clearAll = NSMenuItem(title: L10n.clearAllHistoryMenu,
                                  action: #selector(clearAllHistoryConfirmed), keyEquivalent: "")
        clearAll.target = self
        clearAll.isAlternate = true
        clearAll.keyEquivalentModifierMask = [.option]
        menu.addItem(clearAll)

        let pref = NSMenuItem(title: L10n.preferencesMenu,
                              action: #selector(openPreferences), keyEquivalent: ",")
        pref.target = self
        menu.addItem(pref)

        let cu = NSMenuItem(title: L10n.checkUpdatesMenu,
                            action: #selector(checkUpdatesMenu), keyEquivalent: "")
        cu.target = self
        menu.addItem(cu)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L10n.quitMenu,
                                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func menuTitle(for item: ClipItem) -> String {
        switch item.kind {
        case .image:
            if let ocr = item.ocrText?.trimmingCharacters(in: .whitespacesAndNewlines), !ocr.isEmpty {
                let first = ocr.components(separatedBy: .newlines).first ?? ocr
                return "🖼 " + (first.count > 42 ? String(first.prefix(42)) + "…" : first)
            }
            return L10n.tr("Image", "图片", "画像", "이미지")
        case .file:
            let names = (item.filePaths ?? []).map { URL(fileURLWithPath: $0).lastPathComponent }.joined(separator: ", ")
            return "📁 " + (names.count > 44 ? String(names.prefix(44)) + "…" : names)
        case .text:
            let raw = item.text ?? ""
            let slice = raw.count > 200 ? String(raw.prefix(200)) : raw
            let flat = slice
                .replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return flat.count > 48 ? String(flat.prefix(48)) + "…" : flat
        }
    }

    // MARK: - Menu Actions

    @objc private func togglePopup() { popup.toggle() }
    @objc private func resumeMonitoring() { monitor.resume() }
    @objc private func pause5m() { monitor.pause(for: .minutes(5)) }
    @objc private func pause15m() { monitor.pause(for: .minutes(15)) }
    @objc private func pause60m() { monitor.pause(for: .minutes(60)) }
    @objc private func pauseIndefinitely() { monitor.pause(for: .indefinitely) }

    @objc private func copyRecent(_ sender: NSMenuItem) {
        let idx = sender.tag
        guard idx >= 0, idx < store.items.count else { return }
        let item = store.items[idx]
        guard writeToPasteboard(item, plainOnly: Settings.shared.pastePlainByDefault) else { return }
        monitor.ignoreCurrentChange()
        store.moveToFront(item)
    }

    @objc private func clearUnpinnedHistory() {
        store.clearUnpinned()
    }

    @objc private func clearAllHistoryConfirmed() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = L10n.tr(
            "Clear all clipboard history?",
            "确定要清空全部剪贴板历史吗？",
            "すべての履歴を消去しますか？",
            "모든 클립보드 기록을 지우시겠습니까?"
        )
        alert.informativeText = L10n.tr(
            "This will permanently delete all history items, including pinned favorites.",
            "此操作将永久删除所有记录（包括已置顶收藏的内容），不可撤销。",
            "ピン留めした項目を含むすべての履歴が完全に削除されます。",
            "고정된 즐겨찾기를 포함한 모든 기록이 영구적으로 삭제됩니다."
        )
        alert.alertStyle = .warning
        alert.addButton(withTitle: L10n.tr("Clear All", "全部清空", "すべて消去", "모두 지우기"))
        alert.addButton(withTitle: L10n.tr("Cancel", "取消", "キャンセル", "취소"))
        if alert.runModal() == .alertFirstButtonReturn {
            store.clearAll()
        }
    }

    @objc private func openPreferences() { prefs.show() }
    @objc private func enableAccessibility() { Paster.requestAccessibility() }

    // MARK: - Updates

    @objc private func openUpdatePage() {
        let link = updateURL ?? "https://7757.github.io/FastCut/"
        if let url = URL(string: link) { URLOpener.open(url) }
    }

    @objc private func checkUpdatesMenu() { checkForUpdates(userInitiated: true) }

    private func checkForUpdates(userInitiated: Bool) {
        UpdateChecker.shared.check(userInitiated: userInitiated) { [weak self] outcome in
            guard let self else { return }
            switch outcome {
            case .updateAvailable(let v, let url):
                self.updateVersion = v
                self.updateURL = url
                self.refreshStatusIcon()
                if userInitiated { self.promptDownload(version: v, url: url) }
            case .upToDate(let cur):
                self.updateVersion = nil
                self.updateURL = nil
                self.refreshStatusIcon()
                if userInitiated {
                    self.infoAlert(
                        L10n.tr("You’re Up to Date", "已是最新版本", "最新バージョンです", "최신 버전입니다"),
                        L10n.tr(
                            "FastCut \(cur) is currently the newest version available.",
                            "当前 FastCut \(cur) 已是最新版本。",
                            "現在お使いの FastCut \(cur) は最新です。",
                            "현재 FastCut \(cur) 버전이 최신입니다."
                        )
                    )
                }
            case .failed:
                if userInitiated {
                    NSApp.activate(ignoringOtherApps: true)
                    let alert = NSAlert()
                    alert.messageText = L10n.tr(
                        "Unable to Check for Updates",
                        "暂时无法自动检查更新",
                        "アップデートを確認できませんでした",
                        "업데이트를 확인할 수 없습니다"
                    )
                    alert.informativeText = L10n.tr(
                        "Could not connect to GitHub. You can visit the download page directly to get the latest release.",
                        "连接 GitHub 失败（可能是网络原因）。你可以直接前往官网下载页获取最新版本。",
                        "GitHub に接続できませんでした。公式サイトから最新版を入手できます。",
                        "GitHub에 연결할 수 없습니다. 공식 다운로드 페이지에서 최신 버전을 받을 수 있습니다."
                    )
                    alert.addButton(withTitle: L10n.tr("Open Download Page", "前往下载页", "ダウンロードページへ", "다운로드 페이지 열기"))
                    alert.addButton(withTitle: L10n.tr("Cancel", "取消", "キャンセル", "취소"))
                    if alert.runModal() == .alertFirstButtonReturn,
                       let u = URL(string: UpdateChecker.shared.downloadPage) {
                        URLOpener.open(u)
                    }
                }
            }
        }
    }

    private func promptDownload(version: String, url: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = L10n.tr(
            "FastCut \(version) is Available",
            "发现新版本 \(version)",
            "新しいバージョン \(version) が利用可能です",
            "새 버전 \(version) 출시"
        )
        alert.informativeText = L10n.tr(
            "You are currently running \(UpdateChecker.shared.currentVersion). Would you like to download the update?",
            "当前版本 \(UpdateChecker.shared.currentVersion)，是否前往下载最新版？",
            "現在のバージョンは \(UpdateChecker.shared.currentVersion) です。ダウンロードページを開きますか？",
            "현재 버전은 \(UpdateChecker.shared.currentVersion)입니다. 최신 버전을 다운로드하시겠습니까?"
        )
        alert.addButton(withTitle: L10n.tr("Download", "前往下载", "ダウンロード", "다운로드"))
        alert.addButton(withTitle: L10n.tr("Later", "稍后", "あとで", "나중에"))
        if alert.runModal() == .alertFirstButtonReturn, let u = URL(string: url) {
            URLOpener.open(u)
        }
    }

    private func infoAlert(_ title: String, _ msg: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = msg
        alert.runModal()
    }

    // MARK: - Multi-Mode Paste & Open Flow

    private func performAction(item: ClipItem, action: ClipAction) {
        switch action {
        case .openOrReveal:
            openOrReveal(item)
            return

        case .copyOnly:
            guard writeToPasteboard(item, plainOnly: Settings.shared.pastePlainByDefault) else { return }
            monitor.ignoreCurrentChange()
            store.moveToFront(item)
            reactivatePreviousApp(andPaste: false)
            return

        case .pasteTranslatedText(let tr):
            let pb = NSPasteboard.general
            pb.clearContents()
            pb.setString(tr, forType: .string)
            monitor.ignoreCurrentChange()
            reactivatePreviousApp(andPaste: Settings.shared.autoPaste)
            return

        case .pastePlainOrAlt:
            guard writePlainOrAltToPasteboard(item) else { return }
            monitor.ignoreCurrentChange()
            store.moveToFront(item)
            reactivatePreviousApp(andPaste: Settings.shared.autoPaste)
            return

        case .pasteDefault:
            guard writeToPasteboard(item, plainOnly: Settings.shared.pastePlainByDefault) else { return }
            monitor.ignoreCurrentChange()
            store.moveToFront(item)
            reactivatePreviousApp(andPaste: Settings.shared.autoPaste)
            return
        }
    }

    private func reactivatePreviousApp(andPaste shouldPaste: Bool) {
        let ourBundleID = Bundle.main.bundleIdentifier
        guard let target = popup.previousApp,
              target.bundleIdentifier != ourBundleID else { return }

        guard shouldPaste else {
            target.activate()
            return
        }
        guard Paster.hasAccessibility() else {
            target.activate()
            if !didPromptAccessibility {
                didPromptAccessibility = true
                Paster.requestAccessibility()
            }
            return
        }
        target.activate()
        pasteWhenFrontmost(target)
    }

    private func pasteWhenFrontmost(_ target: NSRunningApplication, attemptsLeft: Int = 30) {
        if NSWorkspace.shared.frontmostApplication?.processIdentifier == target.processIdentifier {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) { Paster.paste() }
            return
        }
        guard attemptsLeft > 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) { [weak self] in
            self?.pasteWhenFrontmost(target, attemptsLeft: attemptsLeft - 1)
        }
    }

    @discardableResult
    private func writeToPasteboard(_ item: ClipItem, plainOnly: Bool) -> Bool {
        let pb = NSPasteboard.general
        switch item.kind {
        case .text:
            pb.clearContents()
            let s = item.text ?? ""
            if !plainOnly, let rtf = store.rtfData(for: item) {
                pb.setData(rtf, forType: .rtf)
            }
            pb.setString(s, forType: .string)
            return true

        case .image:
            guard let pngData = store.imageData(for: item) else { return false }
            pb.clearContents()
            // Write lossless PNG bytes directly (preserves Retina pixels & transparency without TIFF bloat)
            let pbItem = NSPasteboardItem()
            pbItem.setData(pngData, forType: .png)
            if let img = NSImage(data: pngData), let tiff = img.tiffRepresentation {
                pbItem.setData(tiff, forType: .tiff)
            }
            pb.writeObjects([pbItem])
            return true

        case .file:
            let existingURLs = (item.filePaths ?? [])
                .filter { FileManager.default.fileExists(atPath: $0) }
                .map { URL(fileURLWithPath: $0) as NSURL }
            guard !existingURLs.isEmpty else {
                NSSound.beep()
                return false
            }
            pb.clearContents()
            // Do NOT set .string alongside NSURLs: Slack/WeChat/Finder need clean file URL objects!
            pb.writeObjects(existingURLs)
            return true
        }
    }

    /// ⇧↩ action: strictly plain text for .text, POSIX paths for .file, Vision OCR text for .image.
    private func writePlainOrAltToPasteboard(_ item: ClipItem) -> Bool {
        let pb = NSPasteboard.general
        switch item.kind {
        case .text:
            // Alternate of default paste mode: plain when default is rich, rich when default is plain
            return writeToPasteboard(item, plainOnly: !Settings.shared.pastePlainByDefault)

        case .file:
            let joined = (item.filePaths ?? []).joined(separator: "\n")
            guard !joined.isEmpty else { NSSound.beep(); return false }
            pb.clearContents()
            pb.setString(joined, forType: .string)
            return true

        case .image:
            if let ocr = item.ocrText {
                guard !ocr.isEmpty else { NSSound.beep(); return false }
                pb.clearContents()
                pb.setString(ocr, forType: .string)
                return true
            }
            if let url = store.imageURL(for: item) {
                let text = OCRService.recognizeSync(imageURL: url)
                store.updateOCR(id: item.id, text: text)
                if !text.isEmpty {
                    pb.clearContents()
                    pb.setString(text, forType: .string)
                    return true
                }
            }
            NSSound.beep()
            return false
        }
    }

    private func openOrReveal(_ item: ClipItem) {
        switch item.kind {
        case .file:
            let urls = (item.filePaths ?? []).map { URL(fileURLWithPath: $0) }
            let existing = urls.filter { FileManager.default.fileExists(atPath: $0.path) }
            if !existing.isEmpty {
                NSWorkspace.shared.activateFileViewerSelecting(existing)
            } else if let parent = urls.first?.deletingLastPathComponent(),
                      FileManager.default.fileExists(atPath: parent.path) {
                NSWorkspace.shared.open(parent)
            } else {
                NSSound.beep()
            }

        case .image:
            if let url = store.imageURL(for: item) {
                NSWorkspace.shared.open(url)
            }

        case .text:
            let s = (item.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if s.lowercased().hasPrefix("http://") || s.lowercased().hasPrefix("https://") {
                if let u = URL(string: s) { URLOpener.open(u); return }
            }
            if s.lowercased().hasPrefix("www."), let u = URL(string: "https://" + s) {
                URLOpener.open(u); return
            }
            let expanded = (s as NSString).expandingTildeInPath
            if (s.hasPrefix("/") || s.hasPrefix("~/")), FileManager.default.fileExists(atPath: expanded) {
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: expanded)])
                return
            }
            // Fallback: detect first link inside multiline text
            if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue),
               let match = detector.firstMatch(in: s, options: [], range: NSRange(s.startIndex..., in: s)),
               let u = match.url {
                URLOpener.open(u)
                return
            }
            NSSound.beep()
        }
    }
}
