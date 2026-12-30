import AppKit
import Carbon.HIToolbox

extension Notification.Name {
    static let fcHotKeyChanged = Notification.Name("fastcut.hotKeyChanged")
    static let fcScreenshotHotKeyChanged = Notification.Name("fastcut.screenshotHotKeyChanged")
    static let fcMaxHistoryChanged = Notification.Name("fastcut.maxHistoryChanged")
    static let fcLanguageChanged = Notification.Name("fastcut.languageChanged")
}

/// Preferred local AI CLI provider for translation.
enum AIAgentProviderPref: String, CaseIterable, Codable, Identifiable {
    case auto = "auto"
    case agy = "agy"
    case claude = "claude"
    case codex = "codex"
    case ollama = "ollama"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .auto:   return L10n.tr("Auto (Prefer Antigravity agy)", "自动（优先本地 Antigravity agy）", "自動（Antigravity agy を優先）", "자동 (Antigravity agy 우선)")
        case .agy:    return "Antigravity CLI (agy)"
        case .claude: return "Claude Code (claude)"
        case .codex:  return "Codex CLI (codex)"
        case .ollama: return "Ollama (Local)"
        }
    }

    var shortBadge: String {
        switch self {
        case .auto:   return "Auto"
        case .agy:    return "Antigravity · agy"
        case .claude: return "Claude"
        case .codex:  return "Codex"
        case .ollama: return "Ollama"
        }
    }
}

/// User-facing preferences, persisted in UserDefaults.
final class Settings: ObservableObject {
    static let shared = Settings()
    private let d = UserDefaults.standard

    static let defaultExcludedBundleIDs: [String] = [
        "com.apple.Passwords",
        "com.apple.keychainaccess",
        "com.1password.1password",
        "com.agilebits.onepassword7",
        "com.bitwarden.desktop",
        "org.keepassxc.keepassxc",
        "me.proton.pass.catalyst",
        "com.dashlane.Dashlane",
        "com.lastpass.LastPass",
        "in.sinew.Enpass-Desktop",
    ]

    // MARK: - Shortcuts

    @Published var hotKeyCode: UInt32 {
        didSet { d.set(Int(hotKeyCode), forKey: Keys.hotKeyCode) }
    }
    @Published var hotKeyModifiers: UInt32 {
        didSet { d.set(Int(hotKeyModifiers), forKey: Keys.hotKeyModifiers) }
    }

    func applyHotKey(code: UInt32, modifiers: UInt32) {
        hotKeyCode = code
        hotKeyModifiers = modifiers
        NotificationCenter.default.post(name: .fcHotKeyChanged, object: nil)
    }

    func resetHotKey() {
        applyHotKey(code: UInt32(kVK_ANSI_V), modifiers: UInt32(cmdKey | shiftKey))
    }

    @Published var screenshotHotKeyEnabled: Bool {
        didSet {
            d.set(screenshotHotKeyEnabled, forKey: Keys.screenshotHotKeyEnabled)
            NotificationCenter.default.post(name: .fcScreenshotHotKeyChanged, object: nil)
        }
    }
    @Published var screenshotHotKeyCode: UInt32 {
        didSet { d.set(Int(screenshotHotKeyCode), forKey: Keys.screenshotHotKeyCode) }
    }
    @Published var screenshotHotKeyModifiers: UInt32 {
        didSet { d.set(Int(screenshotHotKeyModifiers), forKey: Keys.screenshotHotKeyModifiers) }
    }

    func applyScreenshotHotKey(code: UInt32, modifiers: UInt32, enabled: Bool = true) {
        screenshotHotKeyCode = code
        screenshotHotKeyModifiers = modifiers
        if screenshotHotKeyEnabled != enabled {
            screenshotHotKeyEnabled = enabled
        } else {
            NotificationCenter.default.post(name: .fcScreenshotHotKeyChanged, object: nil)
        }
    }

    func resetScreenshotHotKey() {
        applyScreenshotHotKey(code: UInt32(kVK_ANSI_T), modifiers: UInt32(cmdKey | shiftKey), enabled: true)
    }

    // MARK: - General & Behavior

    @Published var language: AppLanguage {
        didSet {
            d.set(language.rawValue, forKey: Keys.language)
            NotificationCenter.default.post(name: .fcLanguageChanged, object: nil)
        }
    }

    @Published var maxHistory: Int {
        didSet {
            d.set(maxHistory, forKey: Keys.maxHistory)
            NotificationCenter.default.post(name: .fcMaxHistoryChanged, object: nil)
        }
    }

    @Published var autoPaste: Bool {
        didSet { d.set(autoPaste, forKey: Keys.autoPaste) }
    }

    @Published var pastePlainByDefault: Bool {
        didSet { d.set(pastePlainByDefault, forKey: Keys.pastePlainByDefault) }
    }

    @Published var launchAtLogin: Bool {
        didSet {
            d.set(launchAtLogin, forKey: Keys.launchAtLogin)
            LoginItem.set(launchAtLogin)
        }
    }

    @Published var checkForUpdates: Bool {
        didSet { d.set(checkForUpdates, forKey: Keys.checkForUpdates) }
    }

    // MARK: - Privacy

    @Published var ignoreConfidential: Bool {
        didSet { d.set(ignoreConfidential, forKey: Keys.ignoreConfidential) }
    }

    @Published var excludedBundleIDs: [String] {
        didSet { d.set(excludedBundleIDs, forKey: Keys.excludedBundleIDs) }
    }

    func isAppExcluded(_ bundleID: String?) -> Bool {
        guard let id = bundleID?.lowercased(), !id.isEmpty else { return false }
        return excludedBundleIDs.contains { $0.lowercased() == id }
    }

    func addExcludedApp(_ bundleID: String) {
        let trimmed = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isAppExcluded(trimmed) else { return }
        excludedBundleIDs.append(trimmed)
    }

    func removeExcludedApp(_ bundleID: String) {
        excludedBundleIDs.removeAll { $0.caseInsensitiveCompare(bundleID) == .orderedSame }
    }

    // MARK: - AI Translation

    @Published var aiProvider: AIAgentProviderPref {
        didSet { d.set(aiProvider.rawValue, forKey: Keys.aiProvider) }
    }

    @Published var defaultTargetLang: TranslationTargetLang {
        didSet { d.set(defaultTargetLang.rawValue, forKey: Keys.defaultTargetLang) }
    }

    @Published var ollamaModel: String {
        didSet { d.set(ollamaModel, forKey: Keys.ollamaModel) }
    }

    @Published var saveScreenshotsToHistory: Bool {
        didSet { d.set(saveScreenshotsToHistory, forKey: Keys.saveScreenshotsToHistory) }
    }

    // MARK: - Keys & Init

    private enum Keys {
        static let hotKeyCode = "hotKeyCode"
        static let hotKeyModifiers = "hotKeyModifiers"
        static let screenshotHotKeyEnabled = "screenshotHotKeyEnabled"
        static let screenshotHotKeyCode = "screenshotHotKeyCode"
        static let screenshotHotKeyModifiers = "screenshotHotKeyModifiers"
        static let language = "appLanguage"
        static let maxHistory = "maxHistory"
        static let autoPaste = "autoPaste"
        static let pastePlainByDefault = "pastePlainByDefault"
        static let launchAtLogin = "launchAtLogin"
        static let checkForUpdates = "checkForUpdates"
        static let ignoreConfidential = "ignoreConfidential"
        static let excludedBundleIDs = "excludedBundleIDs"
        static let aiProvider = "aiProvider"
        static let defaultTargetLang = "defaultTargetLang"
        static let ollamaModel = "ollamaModel"
        static let saveScreenshotsToHistory = "saveScreenshotsToHistory"
    }

    private init() {
        d.register(defaults: [
            Keys.hotKeyCode: kVK_ANSI_V,
            Keys.hotKeyModifiers: cmdKey | shiftKey,
            Keys.screenshotHotKeyEnabled: true,
            Keys.screenshotHotKeyCode: kVK_ANSI_T,
            Keys.screenshotHotKeyModifiers: cmdKey | shiftKey,
            Keys.language: AppLanguage.auto.rawValue,
            Keys.maxHistory: 200,
            Keys.autoPaste: true,
            Keys.pastePlainByDefault: false,
            Keys.launchAtLogin: false,
            Keys.checkForUpdates: true,
            Keys.ignoreConfidential: true,
            Keys.excludedBundleIDs: Self.defaultExcludedBundleIDs,
            Keys.aiProvider: AIAgentProviderPref.auto.rawValue,
            Keys.defaultTargetLang: TranslationTargetLang.auto.rawValue,
            Keys.ollamaModel: "",
            Keys.saveScreenshotsToHistory: true,
        ])

        hotKeyCode = UInt32(d.integer(forKey: Keys.hotKeyCode))
        hotKeyModifiers = UInt32(d.integer(forKey: Keys.hotKeyModifiers))
        screenshotHotKeyEnabled = d.bool(forKey: Keys.screenshotHotKeyEnabled)
        screenshotHotKeyCode = UInt32(d.integer(forKey: Keys.screenshotHotKeyCode))
        screenshotHotKeyModifiers = UInt32(d.integer(forKey: Keys.screenshotHotKeyModifiers))
        language = AppLanguage(rawValue: d.string(forKey: Keys.language) ?? "") ?? .auto
        maxHistory = max(10, d.integer(forKey: Keys.maxHistory))
        autoPaste = d.bool(forKey: Keys.autoPaste)
        pastePlainByDefault = d.bool(forKey: Keys.pastePlainByDefault)
        launchAtLogin = d.bool(forKey: Keys.launchAtLogin)
        checkForUpdates = d.bool(forKey: Keys.checkForUpdates)
        ignoreConfidential = d.bool(forKey: Keys.ignoreConfidential)
        excludedBundleIDs = d.stringArray(forKey: Keys.excludedBundleIDs) ?? Self.defaultExcludedBundleIDs
        aiProvider = AIAgentProviderPref(rawValue: d.string(forKey: Keys.aiProvider) ?? "") ?? .auto
        defaultTargetLang = TranslationTargetLang(rawValue: d.string(forKey: Keys.defaultTargetLang) ?? "") ?? .auto
        ollamaModel = d.string(forKey: Keys.ollamaModel) ?? ""
        saveScreenshotsToHistory = d.bool(forKey: Keys.saveScreenshotsToHistory)
    }
}
