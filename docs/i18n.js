/* FastCut 2.0 site i18n — English / 简体中文 / 日本語 / 한국어 */
(function () {
  const I18N = {
    en: {
      nav_features: "Features", nav_shortcuts: "Shortcuts", nav_changelog: "Changelog", nav_download: "Download", nav_author: "About the creator",
      btn_download: "Download v2.0", btn_author: "About the creator",
      hero_eyebrow: "FastCut 2.0 · Native macOS · Split Preview & Local AI Translation",
      hero_h1: 'Your Mac clipboard,<br><span class="gradient-text">at lightning speed, now AI-powered</span>',
      hero_sub: "Split-pane live preview, Apple Vision OCR image search, pinning & categories, plus one-key Screenshot Translation powered by your local AI CLI (agy / Claude / Codex / Ollama).<br>Pure native Swift. Zero third-party dependencies.",
      btn_github_view: "View on GitHub",
      hero_meta: "For macOS 14+ · Apple Silicon · Open Source (MIT)",
      feat_kicker: "What’s New in FastCut 2.0", feat_h2: "More than a clipboard — a desktop hub",
      feat_p: "All the speed of pure native Swift, upgraded with split-pane inspection, OCR image search, pinning, and local AI translation.",
      feat1_t: "Split-Pane Live Preview", feat1_d: "780×500 glassmorphic studio: read full code snippets, inspect Retina image dimensions, and click-to-copy HEX / RGB / HSL swatches.",
      feat2_t: "Local AI & Screenshot Translate", feat2_d: "Press ⌘⇧T anywhere to capture & translate a screen region, or ⌘T on any clip — streaming directly through your local agy, Claude, Codex, or Ollama quota.",
      feat3_t: "Apple Vision OCR Search", feat3_d: "Automatically indexes English, Chinese, Japanese, and Korean text inside copied images so screenshots are searchable and extractable via ⌘⌥C.",
      feat4_t: "Pinning & 7 Categories", feat4_d: "Pin favorites with ⌘P into stable ⌘1–9 quick-paste slots, and hit Tab to cycle across All, Pinned, Text, Images, Links, Files, and Colors.",
      feat5_t: "Real Files & Multi-Mode Paste", feat5_d: "Preserves real Finder file objects for Slack/WeChat/Finder, plus ⇧↩ for plain text / POSIX paths / OCR text and ⌘O to open or reveal.",
      feat6_t: "Privacy Suite", feat6_d: "Skips password-manager secrets automatically, supports custom Excluded Apps, and offers timed Pause Recording from the menu bar.",
      feat7_t: "4-Language Native UI", feat7_d: "Built-in English, Simplified Chinese, Japanese, and Korean UI with CJK IME-safe keyboard handling and zero dependencies.",
      feat8_t: "Open Source · MIT", feat8_d: "100% transparent Swift code. Everything stays locally on your Mac. Install with one command or build from source.",
      kbd_kicker: "Keyboard-driven", kbd_h2: "Hands never leave the keyboard",
      kbd_p: "Summon, filter, quick-paste, pin, or screenshot-translate — every workflow has an ergonomic shortcut.",
      kbd_summon: "Open history", kbd_shot_tr: "Screenshot Translate", kbd_quick: "Quick paste 1st–9th",
      kbd_filter: "Switch category", kbd_translate: "AI Translate item", kbd_pin: "Pin / Unpin",
      kbd_paste: "Paste / Paste translation", kbd_plain: "Plain / Path / OCR", kbd_delete: "Delete item", kbd_close: "Close",
      dl_kicker: "Download", dl_h2: "Upgrade to FastCut 2.0", dl_p: "Free and open source, ready in seconds.",
      dl_req: "macOS 14+ · Apple Silicon", copy: "Copy", copied: "Copied", dl_or: "or", dl_downloads: "downloads",
      dl_appbtn: "Download .app", dl_source: "Build from source",
      dl_note: "The one-liner downloads, installs and launches automatically. For a manual .app, <strong>right-click → Open</strong> on first launch (self-signed).",
      clog_kicker: "Changelog", clog_h2: "Always evolving",
      clog_200_1: "New 780×500 glassmorphic split-pane live preview for full text/code, Retina images, HEX/RGB/HSL color cards, and file status.",
      clog_200_2: "Added inline AI Translation (⌘T) and global Screenshot Translate (⌘⇧T) powered by local AI CLIs (Antigravity agy, Claude, Codex, Ollama).",
      clog_200_3: "On-device Apple Vision multilingual OCR makes text inside copied screenshots searchable and one-key extractable (⌘⌥C / ⇧↩).",
      clog_200_4: "Added Pinning (⌘P), 7-category filter strip (Tab), inline ⌘1–9 badges, real Finder file paste, Excluded Apps, and timed Pause Recording.",
      clog_200_5: "Full 4-language in-app UI (EN / 中文 / 日本語 / 한국어) and CJK input-method composition fix.",
      clog_102_1: "Press ⌘1–⌘9 in the popup to paste the 1st–9th item instantly.",
      clog_101_1: "Update check reads the version from GitHub's redirect instead of the API — no rate limit, more reliable.",
      clog_101_2: "The update-check failure dialog now offers a download link instead of a dead end.",
      clog_100_1: "First release — menu-bar clipboard history opened with a global hotkey.",
      clog_100_2: "Text / images / files with type-aware icons; full keyboard control; auto-paste.",
      clog_100_3: "Ignores passwords; persistence; launch at login; in-app update checks.",
      clog_more: "View full changelog →",
      cta_h2: "Make copy-paste & screenshot translation lightning fast.", cta_p: "Free, open source, pure native Swift. Give your Mac a smarter clipboard.",
      foot_tag: "Native, lightweight, open-source clipboard & AI screenshot translation workspace for macOS.",
      foot_author: "By musk", foot_product: "Product", foot_source: "Source",
      foot_repo: "Repository", foot_license: "MIT License", foot_copyright: "Open-source under MIT", visits_label: "views", stat_views: "views", stat_visitors: "visitors",
    },
    zh: {
      nav_features: "功能", nav_shortcuts: "快捷键", nav_changelog: "更新日志", nav_download: "下载", nav_author: "关于作者",
      btn_download: "免费下载 v2.0", btn_author: "关于作者",
      hero_eyebrow: "FastCut 2.0 · 原生 macOS · 双栏预览 & 本地 AI 截图翻译",
      hero_h1: '你的 Mac 剪贴板,<br><span class="gradient-text">快如闪电，更懂 AI</span>',
      hero_sub: "双栏实时预览、Apple Vision 截图搜字、置顶收藏与分类筛选，更可直接复用本机智能体额度（agy / Claude / Codex / Ollama）一键截图翻译。<br>纯 Swift 原生打造，零第三方依赖。",
      btn_github_view: "在 GitHub 查看",
      hero_meta: "适用于 macOS 14 或更高 · Apple Silicon · 开源免费 (MIT)",
      feat_kicker: "FastCut 2.0 全新升级", feat_h2: "不止剪贴板，更是桌面效率中枢",
      feat_p: "保留纯正 Swift 的极致轻快，一次性补齐双栏预览、图片搜字、收藏分类与本地 AI 截图翻译。",
      feat1_t: "双栏毛玻璃实时预览", feat1_d: "780×500 双栏工作台：完整阅读长代码、查看高清大图尺寸、一键复制 HEX/RGB/HSL 色值。",
      feat2_t: "本地智能体 AI 截图翻译", feat2_d: "按 ⌘⇧T 框选屏幕或按 ⌘T 翻译条目，直接复用本机 agy / Claude / Codex / Ollama 额度流式出译文。",
      feat3_t: "Apple Vision 截图搜字", feat3_d: "离线自动识别复制图片中的中/英/日/韩文字，输关键词直接搜出截图，⌘⌥C 一键提取文字。",
      feat4_t: "置顶收藏 & 七大分类", feat4_d: "⌘P 永久置顶并锁定 ⌘1–9 肌肉记忆槽位，按 Tab 键在全部/收藏/文本/图片/链接/文件/颜色间秒切。",
      feat5_t: "真实文件 & 多模式回贴", feat5_d: "保留 Finder 真实文件对象粘入微信/Slack，⇧↩ 纯文本或路径粘贴，⌘O 直接打开链接或访达定位。",
      feat6_t: "隐私保护全副武装", feat6_d: "自动跳过密码管理器敏感项，支持自定义忽略应用列表与菜单栏定时暂停监听。",
      feat7_t: "原生四语 & 输入法友好", feat7_d: "内置中/英/日/韩完整界面本地化，深度适配中文拼音与日韩输入法组词，零第三方依赖。",
      feat8_t: "开源免费 · MIT 协议", feat8_d: "代码 100% 公开透明，历史数据仅保存在你本机，一行命令即可安装或自行编译。",
      kbd_kicker: "键盘驱动", kbd_h2: "双手不离键盘的极致流畅",
      kbd_p: "唤起、筛选、快贴、置顶、截图识字翻译 —— 每一个高频动作都有趁手的按键。",
      kbd_summon: "唤起历史", kbd_shot_tr: "全局截图翻译", kbd_quick: "秒贴第 1–9 条",
      kbd_filter: "切换分类标签", kbd_translate: "AI 翻译当前项", kbd_pin: "置顶收藏",
      kbd_paste: "粘贴 / 粘贴译文", kbd_plain: "纯文本 / 路径 / OCR", kbd_delete: "删除该条", kbd_close: "关闭",
      dl_kicker: "下载", dl_h2: "现在就升级 FastCut 2.0", dl_p: "免费、开源，几秒钟搞定安装。",
      dl_req: "macOS 14 或更高 · Apple Silicon", copy: "复制", copied: "已复制", dl_or: "或", dl_downloads: "次下载",
      dl_appbtn: "下载 .app", dl_source: "源码构建",
      dl_note: "一行命令自动下载、安装并启动。手动下载 .app 时，首次打开请<strong>右键 → 打开</strong>（应用为自签名）。",
      clog_kicker: "更新日志", clog_h2: "持续进化中",
      clog_200_1: "全新 780×500 双栏毛玻璃工作台：支持长代码全文、高清大图、HEX/RGB/HSL 色卡与文件状态实时预览。",
      clog_200_2: "新增本地智能体 AI 翻译（⌘T）与全局截图识字翻译（⌘⇧T），直接复用本机 Antigravity agy / Claude / Codex / Ollama 额度流式输出。",
      clog_200_3: "内置原生 Apple Vision 多语图片 OCR，复制的截图可直接通过关键词搜索并一键提取文字（⌘⌥C / ⇧↩）。",
      clog_200_4: "新增置顶收藏（⌘P）、七大分类筛选栏（Tab 切换）、行内 ⌘1–9 快捷键角标、真实 Finder 文件粘贴、忽略应用列表与定时暂停监听。",
      clog_200_5: "完整支持中/英/日/韩四语原生界面，并彻底修复中文/日韩输入法组词按键冲突。",
      clog_102_1: "在弹窗里按 ⌘1–⌘9 可直接粘贴第 1–9 条。",
      clog_101_1: "更新检查改用 GitHub 重定向解析,不再受 API 速率限制,更稳定。",
      clog_101_2: "检查更新失败时提供「前往下载页」入口,不再是死胡同。",
      clog_100_1: "首个版本:菜单栏剪贴板历史,全局快捷键唤起。",
      clog_100_2: "文本 / 图片 / 文件,按类型区分图标;键盘全操作;自动回贴。",
      clog_100_3: "隐私忽略密码内容;持久化;开机自启;应用内更新检查。",
      clog_more: "查看完整更新日志 →",
      cta_h2: "让复制粘贴与截图翻译，快如闪电。", cta_p: "免费、开源、纯正原生。给你的 Mac 装上真正懂你的剪贴板工作台。",
      foot_tag: "原生、轻量、开源的 macOS 智能剪贴板与 AI 截图翻译工作台。",
      foot_author: "作者 · musk", foot_product: "产品", foot_source: "源码",
      foot_repo: "GitHub 仓库", foot_license: "MIT 许可证", foot_copyright: "基于 MIT 协议开源", visits_label: "次访问", stat_views: "浏览量", stat_visitors: "访客",
    },
    ja: {
      nav_features: "機能", nav_shortcuts: "ショートカット", nav_changelog: "変更履歴", nav_download: "ダウンロード", nav_author: "作者について",
      btn_download: "v2.0 を無料ダウンロード", btn_author: "作者について",
      hero_eyebrow: "FastCut 2.0 · ネイティブ macOS · 分割プレビュー & ローカル AI 翻訳",
      hero_h1: 'あなたの Mac のクリップボードを<br><span class="gradient-text">稲妻の速さで、さらに AI で賢く</span>',
      hero_sub: "2 ペイン・ライブプレビュー、Apple Vision 画像 OCR 検索、ピン留め＆カテゴリ分類に加え、ローカル AI エージェント（agy / Claude / Codex / Ollama）を活用したスクリーンショット翻訳を搭載。<br>純粋な Swift 製・外部依存ゼロ。",
      btn_github_view: "GitHub で見る",
      hero_meta: "macOS 14 以降 · Apple Silicon · オープンソース (MIT)",
      feat_kicker: "FastCut 2.0 の進化", feat_h2: "クリップボードを超えたデスクトップ中枢",
      feat_p: "純粋な Swift の圧倒的な軽快さはそのままに、2 ペインプレビュー・画像内文字検索・AI スクショ翻訳を統合。",
      feat1_t: "2 ペイン・ライブプレビュー", feat1_d: "780×500 のすりガラス UI：長文コードの閲覧、高解像度画像のサイズ確認、HEX/RGB/HSL カラーのワンクリックコピー。",
      feat2_t: "ローカル AI & スクショ翻訳", feat2_d: "⌘⇧T で画面を範囲選択して即翻訳、または ⌘T で履歴をストリーミング翻訳。手元の agy / Claude / Codex / Ollama 枠をそのまま活用。",
      feat3_t: "Apple Vision 画像 OCR 検索", feat3_d: "画像内の日・英・中・韓テキストを自動認識。キーワードでスクリーンショットを検索し、⌘⌥C で文字だけ抽出。",
      feat4_t: "ピン留め & 7 カテゴリ切替", feat4_d: "⌘P で重要項目を永久固定（⌘1–9 スロット維持）。Tab キーですべて・ピン・テキスト・画像・リンク・ファイル・色を瞬時に切替。",
      feat5_t: "実ファイル & 多彩な貼付モード", feat5_d: "Finder の実ファイル参照を保持して Slack 等へそのまま添付。⇧↩ でプレーン/パス/OCR 貼付、⌘O で開く・Finder 表示。",
      feat6_t: "徹底したプライバシー保護", feat6_d: "パスワード管理アプリの機密項目を自動無視。除外アプリ指定やメニューバーからの一時停止タイマーに対応。",
      feat7_t: "4 言語ネイティブ UI & IME 対応", feat7_d: "日本語・英語・中国語・韓国語 UI を標準搭載。日本語かな漢字変換中のキー競合も完全に解消。",
      feat8_t: "オープンソース · MIT", feat8_d: "コードは 100% 公開、履歴データは Mac ローカルのみに保存。ワンライナーで即導入。",
      kbd_kicker: "キーボード操作", kbd_h2: "手はキーボードから離れない",
      kbd_p: "呼び出し、絞り込み、即貼り付け、ピン留め、スクショ翻訳まですべてキーボードで完結。",
      kbd_summon: "履歴を開く", kbd_shot_tr: "スクショ翻訳", kbd_quick: "1–9 番目を即貼付",
      kbd_filter: "カテゴリ切替", kbd_translate: "AI 翻訳を実行", kbd_pin: "ピン留め切替",
      kbd_paste: "貼付 / 翻訳を貼付", kbd_plain: "プレーン / パス / OCR", kbd_delete: "項目を削除", kbd_close: "閉じる",
      dl_kicker: "ダウンロード", dl_h2: "FastCut 2.0 を今すぐ体験", dl_p: "無料・オープンソース、数秒で完了。",
      dl_req: "macOS 14 以降 · Apple Silicon", copy: "コピー", copied: "コピー済み", dl_or: "または", dl_downloads: "ダウンロード",
      dl_appbtn: ".app をダウンロード", dl_source: "ソースからビルド",
      dl_note: "ワンライナーが自動でダウンロード・インストール・起動。手動の .app は初回<strong>右クリック → 開く</strong>（自己署名）。",
      clog_kicker: "変更履歴", clog_h2: "継続的に進化中",
      clog_200_1: "780×500 の 2 ペイン・ライブプレビュー（全文コード、高解像度画像、HEX/RGB/HSL カラーカード、ファイル状態）。",
      clog_200_2: "ローカル AI CLI（Antigravity agy / Claude / Codex / Ollama）によるインライン AI 翻訳（⌘T）とグローバル・スクショ翻訳（⌘⇧T）。",
      clog_200_3: "オンデバイス Apple Vision 多言語 OCR により、画像内テキストの全文検索とワンキー抽出（⌘⌥C / ⇧↩）に対応。",
      clog_200_4: "ピン留め（⌘P）、7 カテゴリ切替（Tab）、⌘1–9 行内バッジ、Finder 実ファイル貼付、除外アプリ、記録一時停止を追加。",
      clog_200_5: "日/英/中/韓の 4 言語アプリ内 UI に完全対応し、日本語・中国語・韓国語 IME 変換中のキー操作を修正。",
      clog_102_1: "ポップアップで ⌘1–⌘9 を押すと 1–9 番目を即座に貼り付け。",
      clog_101_1: "更新確認を API ではなく GitHub のリダイレクトで取得 —— レート制限なしで安定。",
      clog_101_2: "更新確認の失敗時に、ダウンロードページへの導線を追加。",
      clog_100_1: "初回リリース —— メニューバーのクリップボード履歴をホットキーで。",
      clog_100_2: "テキスト/画像/ファイルを種類別アイコンで表示、キーボード操作、自動貼り付け。",
      clog_100_3: "パスワードを無視、永続化、ログイン時起動、アプリ内更新確認。",
      clog_more: "完全な変更履歴を見る →",
      cta_h2: "コピペもスクショ翻訳も、稲妻の速さに。", cta_p: "無料・オープンソース・ネイティブ。あなたの Mac に賢いクリップボードを。",
      foot_tag: "ネイティブで軽量、オープンソースの macOS クリップボード & AI 翻訳ワークスペース。",
      foot_author: "作者 · musk", foot_product: "製品", foot_source: "ソース",
      foot_repo: "リポジトリ", foot_license: "MIT ライセンス", foot_copyright: "MIT ライセンスで公開", visits_label: "アクセス", stat_views: "ビュー", stat_visitors: "訪問者",
    },
    ko: {
      nav_features: "기능", nav_shortcuts: "단축키", nav_changelog: "변경 이력", nav_download: "다운로드", nav_author: "만든 사람",
      btn_download: "v2.0 무료 다운로드", btn_author: "만든 사람",
      hero_eyebrow: "FastCut 2.0 · 네이티브 macOS · 분할 미리보기 & 로컬 AI 번역",
      hero_h1: '당신의 Mac 클립보드를<br><span class="gradient-text">번개처럼 빠르게, 이제 AI까지</span>',
      hero_sub: "2단 분할 실시간 미리보기, Apple Vision 이미지 OCR 검색, 고정 및 카테고리 필터, 그리고 로컬 AI 에이전트(agy / Claude / Codex / Ollama) 할당량을 활용한 원키 스크린샷 번역.<br>순수 네이티브 Swift · 외부 의존성 제로.",
      btn_github_view: "GitHub에서 보기",
      hero_meta: "macOS 14 이상 · Apple Silicon · 오픈소스 (MIT)",
      feat_kicker: "FastCut 2.0 대규모 업그레이드", feat_h2: "클립보드를 넘어선 데스크톱 생산성 허브",
      feat_p: "순수 Swift의 압도적인 가벼움은 그대로, 분할 미리보기·이미지 텍스트 검색·로컬 AI 번역을 하나로 담았습니다.",
      feat1_t: "2단 분할 실시간 미리보기", feat1_d: "780×500 글래스모피즘 워크스페이스: 긴 코드 전문, 고해상도 이미지 정보, 클릭 복사 가능한 HEX/RGB/HSL 색상 카드.",
      feat2_t: "로컬 AI & 스크린샷 번역", feat2_d: "어디서든 ⌘⇧T로 화면 영역을 캡처해 번역하거나 ⌘T로 항목을 스트리밍 번역 — 로컬 agy / Claude / Codex / Ollama 할당량 직접 활용.",
      feat3_t: "Apple Vision OCR 검색", feat3_d: "복사한 이미지 속 한/영/중/일 텍스트를 자동 인식하여 키워드로 스크린샷을 찾고 ⌘⌥C로 텍스트만 즉시 추출.",
      feat4_t: "상단 고정 & 7개 카테고리", feat4_d: "⌘P로 자주 쓰는 항목 영구 고정(⌘1–9 슬롯 유지), Tab 키로 전체·고정·텍스트·이미지·링크·파일·색상 즉시 전환.",
      feat5_t: "실제 파일 & 다중 붙여넣기", feat5_d: "Finder 실제 파일 객체를 보존해 메신저/Finder에 그대로 첨부, ⇧↩로 순수 텍스트/경로/OCR 붙여넣기, ⌘O로 열기.",
      feat6_t: "빈틈없는 개인정보 보호", feat6_d: "비밀번호 관리자의 민감 항목 자동 무시, 제외 앱 지정 및 메뉴 막대 기록 일시정지 타이머 지원.",
      feat7_t: "4개 국어 네이티브 UI", feat7_d: "한국어·영어·중국어·일본어 완벽 현지화 및 한글 입력기(IME) 조합 키 충돌 완벽 해결.",
      feat8_t: "오픈소스 · MIT 라이선스", feat8_d: "100% 투명한 소스 코드, 모든 기록은 내 Mac에만 저장. 한 줄 명령으로 즉시 설치하세요.",
      kbd_kicker: "키보드 중심", kbd_h2: "손은 키보드를 떠나지 않아요",
      kbd_p: "호출, 필터링, 빠른 붙여넣기, 고정, 스크린샷 번역까지 전 과정을 키보드로.",
      kbd_summon: "기록 열기", kbd_shot_tr: "전역 스크린샷 번역", kbd_quick: "1–9번째 즉시 붙여넣기",
      kbd_filter: "카테고리 전환", kbd_translate: "AI 번역 실행", kbd_pin: "상단 고정/해제",
      kbd_paste: "붙여넣기 / 번역문 붙여넣기", kbd_plain: "순수 텍스트 / 경로 / OCR", kbd_delete: "항목 삭제", kbd_close: "닫기",
      dl_kicker: "다운로드", dl_h2: "지금 FastCut 2.0 업그레이드", dl_p: "무료·오픈소스, 몇 초면 끝.",
      dl_req: "macOS 14 이상 · Apple Silicon", copy: "복사", copied: "복사됨", dl_or: "또는", dl_downloads: "다운로드",
      dl_appbtn: ".app 다운로드", dl_source: "소스 빌드",
      dl_note: "한 줄 명령이 자동으로 내려받아 설치·실행합니다. 수동 .app은 처음에 <strong>오른쪽 클릭 → 열기</strong>(자체 서명).",
      clog_kicker: "변경 이력", clog_h2: "계속 진화하는 중",
      clog_200_1: "새로운 780×500 2단 분할 실시간 미리보기(전체 텍스트/코드, 고해상도 이미지, HEX/RGB/HSL 색상 카드, 파일 상태).",
      clog_200_2: "로컬 AI CLI(Antigravity agy, Claude, Codex, Ollama) 기반 인라인 AI 번역(⌘T) 및 전역 스크린샷 번역(⌘⇧T) 추가.",
      clog_200_3: "온디바이스 Apple Vision 다국어 OCR로 스크린샷 내 텍스트 검색 및 원키 텍스트 추출(⌘⌥C / ⇧↩) 지원.",
      clog_200_4: "상단 고정(⌘P), 7개 카테고리 필터(Tab), 행 내 ⌘1–9 배지, 실제 Finder 파일 붙여넣기, 제외 앱 및 기록 일시정지 추가.",
      clog_200_5: "한/영/중/일 4개 국어 네이티브 앱 UI 완벽 지원 및 한글/중/일 IME 입력기 조합 키 충돌 해결.",
      clog_102_1: "팝업에서 ⌘1–⌘9로 1–9번째 항목을 바로 붙여넣기.",
      clog_101_1: "업데이트 확인을 API 대신 GitHub 리디렉션으로 —— 속도 제한 없이 안정적.",
      clog_101_2: "업데이트 확인 실패 시 다운로드 페이지 링크를 제공합니다.",
      clog_100_1: "첫 릴리스 —— 메뉴 막대 클립보드 기록을 단축키로.",
      clog_100_2: "텍스트/이미지/파일 타입별 아이콘, 키보드 조작, 자동 붙여넣기.",
      clog_100_3: "비밀번호 무시, 영구 저장, 로그인 시 시작, 앱 내 업데이트 확인.",
      clog_more: "전체 변경 이력 보기 →",
      cta_h2: "복사-붙여넣기와 스크린샷 번역을, 번개처럼.", cta_p: "무료·오픈소스·네이티브. 당신의 Mac에 더 똑똑한 클립보드를.",
      foot_tag: "네이티브하고 가벼운 오픈소스 macOS 클립보드 & AI 스크린샷 번역 워크스페이스.",
      foot_author: "제작 · musk", foot_product: "제품", foot_source: "소스",
      foot_repo: "저장소", foot_license: "MIT 라이선스", foot_copyright: "MIT 라이선스로 공개", visits_label: "조회", stat_views: "조회수", stat_visitors: "방문자",
    },
  };

  const LABEL = { en: "English", zh: "中文", ja: "日本語", ko: "한국어" };
  const HTML_LANG = { en: "en", zh: "zh-CN", ja: "ja", ko: "ko" };

  function applyLang(lang) {
    if (!I18N[lang]) lang = "en";
    window.__fcLang = lang;
    document.documentElement.lang = HTML_LANG[lang];
    const dict = I18N[lang];
    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const k = el.getAttribute("data-i18n");
      if (dict[k] != null) el.innerHTML = dict[k];
    });
    const cur = document.getElementById("lang-cur");
    if (cur) cur.textContent = LABEL[lang];
    document.querySelectorAll(".lang-menu [data-lang]").forEach((b) =>
      b.classList.toggle("active", b.getAttribute("data-lang") === lang)
    );
    try { localStorage.setItem("fc_lang", lang); } catch (e) {}
    if (typeof renderStat === "function") renderStat();
  }

  function detectLang() {
    try { const s = localStorage.getItem("fc_lang"); if (s && I18N[s]) return s; } catch (e) {}
    const n = (navigator.language || "en").toLowerCase();
    if (n.indexOf("zh") === 0) return "zh";
    if (n.indexOf("ja") === 0) return "ja";
    if (n.indexOf("ko") === 0) return "ko";
    return "en";
  }

  window.fcApplyLang = applyLang;

  var statData = { views: null, visitors: null, metric: "views" };
  function renderStat() {
    var el = document.getElementById("stat");
    if (!el) return;
    var v = statData[statData.metric];
    if (v == null) return;
    var d = I18N[window.__fcLang] || I18N.en;
    document.getElementById("stat-num").textContent = v;
    document.getElementById("stat-label").textContent =
      statData.metric === "views" ? d.stat_views : d.stat_visitors;
    el.hidden = false;
  }
  var statEl = document.getElementById("stat");
  if (statEl) statEl.addEventListener("click", function () {
    statData.metric = statData.metric === "views" ? "visitors" : "views";
    renderStat();
  });

  applyLang(detectLang());

  fetch("https://musk-lai.goatcounter.com/counter/TOTAL.json")
    .then(function (r) { return r.ok ? r.json() : Promise.reject(); })
    .then(function (d) { statData.views = d.count; statData.visitors = d.count_unique; renderStat(); })
    .catch(function () {});

  const box = document.getElementById("lang");
  document.querySelectorAll(".lang-menu [data-lang]").forEach((b) =>
    b.addEventListener("click", () => { applyLang(b.getAttribute("data-lang")); if (box) box.classList.remove("open"); })
  );
  const btn = document.querySelector(".lang-btn");
  if (btn) btn.addEventListener("click", (e) => { e.stopPropagation(); if (box) box.classList.toggle("open"); });
  document.addEventListener("click", () => { if (box) box.classList.remove("open"); });

  const copyBtn = document.getElementById("copy-btn");
  if (copyBtn) copyBtn.addEventListener("click", () => {
    const cmd = document.getElementById("install-cmd").textContent;
    navigator.clipboard.writeText(cmd).then(() => {
      const d = I18N[window.__fcLang] || I18N.en;
      copyBtn.textContent = d.copied;
      setTimeout(() => { copyBtn.textContent = d.copy; }, 1500);
    }).catch(() => {});
  });
})();
