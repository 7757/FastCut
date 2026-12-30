import Foundation

/// Supported UI languages for FastCut.
enum AppLanguage: String, CaseIterable, Codable, Identifiable {
    case auto = "auto"
    case zhHans = "zh-Hans"
    case en = "en"
    case ja = "ja"
    case ko = "ko"

    var id: String { rawValue }

    /// Resolved concrete language (never `.auto`).
    var resolved: AppLanguage {
        guard self == .auto else { return self }
        let pref = (Locale.preferredLanguages.first ?? "en").lowercased()
        if pref.hasPrefix("zh") { return .zhHans }
        if pref.hasPrefix("ja") { return .ja }
        if pref.hasPrefix("ko") { return .ko }
        return .en
    }

    var locale: Locale {
        switch resolved {
        case .zhHans: return Locale(identifier: "zh-Hans")
        case .ja:     return Locale(identifier: "ja")
        case .ko:     return Locale(identifier: "ko")
        default:      return Locale(identifier: "en")
        }
    }

    var displayName: String {
        switch self {
        case .auto:   return L10n.tr("Follow System", "跟随系统", "システム設定に従う", "시스템 설정 따르기")
        case .zhHans: return "简体中文"
        case .en:     return "English"
        case .ja:     return "日本語"
        case .ko:     return "한국어"
        }
    }
}

/// Target languages for AI Translation.
enum TranslationTargetLang: String, CaseIterable, Codable, Identifiable {
    case auto = "auto"
    case zhHans = "zh-Hans"
    case en = "en"
    case ja = "ja"
    case ko = "ko"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .auto:   return L10n.tr("Auto", "智能互译", "自動判別", "자동 감지")
        case .zhHans: return "简体中文"
        case .en:     return "English"
        case .ja:     return "日本語"
        case .ko:     return "한국어"
        }
    }

    var shortBadge: String {
        switch self {
        case .auto:   return L10n.tr("Auto", "自动", "自動", "자동")
        case .zhHans: return "中文"
        case .en:     return "EN"
        case .ja:     return "日本語"
        case .ko:     return "한국어"
        }
    }

    /// English name used inside the LLM prompt so any model understands unambiguously.
    var promptLanguageName: String {
        switch self {
        case .auto:   return "Simplified Chinese"
        case .zhHans: return "Simplified Chinese (简体中文)"
        case .en:     return "English"
        case .ja:     return "Japanese (日本語)"
        case .ko:     return "Korean (한국어)"
        }
    }

    /// Resolve `.auto` given source text and current UI language.
    func resolve(forSource text: String) -> TranslationTargetLang {
        guard self == .auto else { return self }
        let dominant = Self.detectDominantScript(text)
        let ui = Settings.shared.language.resolved
        switch ui {
        case .zhHans:
            return dominant == .chinese ? .en : .zhHans
        case .ja:
            return dominant == .japanese ? .en : .ja
        case .ko:
            return dominant == .korean ? .en : .ko
        default:
            return dominant == .english ? .zhHans : .en
        }
    }

    private enum ScriptKind { case chinese, japanese, korean, english, other }

    private static func detectDominantScript(_ s: String) -> ScriptKind {
        var letters = 0
        var han = 0
        var kana = 0
        var hangul = 0
        var latin = 0
        for sc in s.unicodeScalars.prefix(1500) {
            let v = sc.value
            if (0x3040...0x30FF).contains(v) || (0x31F0...0x31FF).contains(v) {
                kana += 1; letters += 1
            } else if (0xAC00...0xD7AF).contains(v) || (0x1100...0x11FF).contains(v) || (0x3130...0x318F).contains(v) {
                hangul += 1; letters += 1
            } else if (0x4E00...0x9FFF).contains(v) || (0x3400...0x4DBF).contains(v) {
                han += 1; letters += 1
            } else if (0x0041...0x005A).contains(v) || (0x0061...0x007A).contains(v) {
                latin += 1; letters += 1
            } else if sc.properties.isAlphabetic {
                letters += 1
            }
        }
        guard letters > 0 else { return .other }
        if kana > 0 && Double(kana + han) / Double(letters) > 0.15 { return .japanese }
        if Double(hangul) / Double(letters) > 0.15 { return .korean }
        if Double(han) / Double(letters) > 0.18 { return .chinese }
        if Double(latin) / Double(letters) > 0.5 { return .english }
        return .other
    }
}

/// Zero-dependency 4-language localization helper.
enum L10n {
    static var current: AppLanguage { Settings.shared.language.resolved }
    static var locale: Locale { Settings.shared.language.locale }

    static func tr(_ en: String, _ zh: String, _ ja: String, _ ko: String) -> String {
        switch current {
        case .zhHans: return zh
        case .ja:     return ja
        case .ko:     return ko
        default:      return en
        }
    }

    // MARK: - Relative time & counts

    static func relativeTime(_ date: Date) -> String {
        let diff = Date().timeIntervalSince(date)
        if diff < 12 {
            return tr("just now", "刚刚", "たった今", "방금")
        }
        let fmt = RelativeDateTimeFormatter()
        fmt.locale = locale
        fmt.unitsStyle = .abbreviated
        return fmt.localizedString(for: date, relativeTo: Date())
    }

    static func timestamp(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = locale
        fmt.dateStyle = .short
        fmt.timeStyle = .medium
        return fmt.string(from: date)
    }

    static func itemCount(_ n: Int) -> String {
        switch current {
        case .zhHans: return "\(n) 条记录"
        case .ja:     return "\(n) 件"
        case .ko:     return "\(n)개 항목"
        default:      return n == 1 ? "1 item" : "\(n) items"
        }
    }

    static func charCount(_ n: Int) -> String {
        switch current {
        case .zhHans: return "\(n) 字符"
        case .ja:     return "\(n) 文字"
        case .ko:     return "\(n)자"
        default:      return n == 1 ? "1 char" : "\(n) chars"
        }
    }

    static func wordCount(_ n: Int) -> String {
        switch current {
        case .zhHans: return "\(n) 词"
        case .ja:     return "\(n) 語"
        case .ko:     return "\(n)단어"
        default:      return n == 1 ? "1 word" : "\(n) words"
        }
    }

    static func lineCount(_ n: Int) -> String {
        switch current {
        case .zhHans: return "\(n) 行"
        case .ja:     return "\(n) 行"
        case .ko:     return "\(n)줄"
        default:      return n == 1 ? "1 line" : "\(n) lines"
        }
    }

    static func fileCount(_ n: Int) -> String {
        switch current {
        case .zhHans: return "\(n) 个文件"
        case .ja:     return "\(n) 個のファイル"
        case .ko:     return "파일 \(n)개"
        default:      return n == 1 ? "1 file" : "\(n) files"
        }
    }

    static func byteSize(_ bytes: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }

    // MARK: - Common UI Strings

    static var searchPlaceholder: String {
        tr("Search clipboard, OCR text, or app…",
           "搜索剪贴板、图片文字 (OCR) 或来源应用…",
           "クリップボード・画像内文字 (OCR)・アプリを検索…",
           "클립보드, 이미지 텍스트(OCR) 또는 앱 검색…")
    }

    static var emptyClipboard: String {
        tr("Nothing copied yet", "还没有复制过内容", "まだコピー履歴がありません", "아직 복사한 항목이 없습니다")
    }

    static var emptyMatches: String {
        tr("No matching items", "没有匹配的记录", "一致する項目がありません", "일치하는 항목이 없습니다")
    }

    static var showHistoryMenu: String {
        tr("Show Clipboard History", "打开剪贴板历史", "クリップボード履歴を表示", "클립보드 기록 열기")
    }

    static var screenshotTranslateMenu: String {
        tr("Screenshot Translate…", "截图识字翻译…", "スクリーンショット翻訳…", "스크린샷 번역…")
    }

    static var preferencesMenu: String {
        tr("Preferences…", "偏好设置…", "設定…", "환경설정…")
    }

    static var checkUpdatesMenu: String {
        tr("Check for Updates…", "检查更新…", "アップデートを確認…", "업데이트 확인…")
    }

    static var quitMenu: String {
        tr("Quit FastCut", "退出 FastCut", "FastCut を終了", "FastCut 종료")
    }

    static var clearHistoryMenu: String {
        tr("Clear Unpinned History", "清空未置顶历史", "ピン留め以外の履歴を消去", "고정되지 않은 기록 지우기")
    }

    static var clearAllHistoryMenu: String {
        tr("Clear All History (Including Pinned)…", "清空全部历史（含置顶）…", "すべての履歴を消去（ピン留め含む）…", "모든 기록 지우기(고정 포함)…")
    }

    static var enableAccessibilityMenu: String {
        tr("Enable Auto-Paste (Accessibility)…", "开启自动回贴（辅助功能权限）…", "自動貼り付けを有効化（アクセシビリティ）…", "자동 붙여넣기 활성화(손쉬운 사용)…")
    }
}
