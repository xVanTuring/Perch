(function () {
  "use strict";

  // ---- Simplified-Chinese strings. English is read from the baked-in DOM. ----
  var ZH = {
    "nav.features": "功能",
    "nav.download": "下载",
    "nav.sponsor": "赞助",

    "hero.eyebrow": "原生 · 菜单栏常驻 · macOS 15+",
    "hero.title": "常驻菜单栏的便签。",
    "hero.lede": "macOS 原生便签与速记 —— 全局快捷键、多窗浮窗、Markdown，可选 iCloud 文件夹同步。无 Dock 图标，不占地方。",
    "hero.download": "下载 macOS 版",
    "hero.github": "在 GitHub 查看",
    "hero.req": "需要 macOS 15.0 或更高版本 · 免费开源 · 通过 Sparkle 自动更新",

    "f.float.title": "浮窗便签",
    "f.float.body": "6 色调色板，三种排版模式。给便签打上 Pin，下次启动自动恢复 —— 关掉 App 也不丢现场。",
    "f.float.li1": "<b>Free</b> —— 屏幕上任意摆放。",
    "f.float.li2": "<b>Stack</b> —— 层叠 cascade，选中谁谁滑到最下方完整可见。",
    "f.float.li3": "<b>Tile</b> —— 自动平铺成网格，拖动即可重排。",
    "f.float.li4": "常驻最上层（可从菜单栏切换，或绑定全局快捷键）、双击折叠、失焦半透明。",

    "f.tile.title": "平铺、重排、一眼全见",
    "f.tile.body": "Tile 模式把所有打开的便签自动排成网格，拖动一个，其余自动让位 —— 整块白板一目了然。",

    "f.menu.title": "一切，一键之遥",
    "f.menu.body": "Perch 常驻菜单栏 —— 无 Dock 图标、无主菜单噪音。一键新建便签、查看最近便签、Show/Hide All、打开管理窗口、切换布局与设置。",
    "f.menu.li1": "菜单里直接列出最近便签 —— 一点即跳。",
    "f.menu.li2": "<b>Show / Hide All Stickies</b> 一次性收起或唤回整个工作集。",
    "f.menu.li3": "100% 原生 AppKit + SwiftUI —— 快、轻，无 Electron。",

    "f.capture.title": "随处速记",
    "f.capture.body": "全局快捷键（默认 ⌘⇧N，可完全自定义）在任何 App 里拉起速记窗口。通过辅助功能 API 抓选中文本、读剪贴板，或直接空白起笔。",
    "f.capture.li1": "<b>AX + 白名单</b> —— 按 bundle ID 抓 frontmost App 的选中文本。",
    "f.capture.li2": "<b>仅剪贴板</b> —— 不调 AX，直接用剪贴板内容预填。",
    "f.capture.li3": "<b>关闭</b> —— 一个空白窗口，记下灵感。",

    "f.md.title": "实时 Markdown 编辑器",
    "f.md.body": "边打字边内联渲染 Markdown —— 无模式切换、不用双击进编辑态，你编辑的就是你阅读的那一面。写纯文本也一样顺手，没有标记就没有样式。",
    "f.md.li1": "<b>所见即所得</b> —— 标题、粗体、列表、引用，边写边渲染。",
    "f.md.li2": "代码块语法高亮、内联图片、LaTeX 数学公式。",
    "f.md.li3": "<b>任务清单</b> —— <code>- [ ]</code> 复选框，标题栏上带实时完成度环。",
    "f.md.li4": "全局字号（12–24），实时同步到每一个打开的窗口。",

    "g.manager.title": "管理窗口",
    "g.manager.body": "原生侧栏 —— 分组、Ungrouped、Archive、Trash。拖便签进分组、全文搜索、右键重命名/移动，以及多选批量操作。",

    "g.tasks.title": "全部任务，一处汇总",
    "g.tasks.body": "内置视图把所有笔记里未勾选的任务汇总到一起，按笔记分组。勾掉一项就直接回写源笔记 —— 打开的窗口实时同步。子任务还没完成时，已完成的父任务仍会保留，嵌套待办不丢上下文。",

    "g.trash.title": "软删除与回收站",
    "g.trash.body": "删除进 Trash。超过 N 天（默认 30，可调 7–365）的旧条目在启动时清理 —— 与 macOS Notes、Mail 一致。",

    "g.io.title": "导入 · 导出 · 备份",
    "g.io.body": "单条或批量 Markdown 导出，以及整库导出 / 导入（SQLite 或 Markdown）。Restore 按 UUID 去重，不覆盖现有数据。",

    "g.icloud.title": "可选 iCloud 文件夹同步",
    "g.icloud.body": "默认关闭。开启后通过 iCloud 云盘文件夹在多台 Mac 之间同步便签、分组和图片，也支持选择 Dropbox、Syncthing 等工具管理的同步文件夹。",

    "g.l10n.title": "多语言支持",
    "g.l10n.body": "内置英文、简体中文与日文。默认跟随系统语言，也可在设置 → 通用中自由切换。",

    "g.safety.title": "数据安全优先",
    "g.safety.body": "存储加载失败时 Perch 绝不静默销毁 —— 会把 sqlite/shm/wal 三件套备份到桌面并弹窗提示后再退出。",

    "g.oss.title": "免费且开源",
    "g.oss.body": "已签名、已公证、完全开源。通过 Sparkle 自动更新。macOS 15+。",

    "dl.title": "获取 Perch",
    "dl.body": "免费开源。下载已签名、已公证的构建 —— 之后会自动更新。",
    "dl.all": "全部版本",
    "dl.sponsor": "赞助支持开发："
  };

  // ---- Japanese strings. ----
  var JA = {
    "nav.features": "機能",
    "nav.download": "ダウンロード",
    "nav.sponsor": "支援",

    "hero.eyebrow": "ネイティブ · メニューバー常駐 · macOS 15+",
    "hero.title": "メニューバーに常駐する付箋アプリ。",
    "hero.lede": "macOS ネイティブの付箋とクイックキャプチャ —— グローバルショートカット、複数フローティングウィンドウ、Markdown、任意で使える iCloud フォルダ同期。Dock アイコンなしですっきり使えます。",
    "hero.download": "macOS 版をダウンロード",
    "hero.github": "GitHub で見る",
    "hero.req": "macOS 15.0 以降が必要 · 無料・オープンソース · Sparkle で自動アップデート",

    "f.float.title": "フローティング付箋",
    "f.float.body": "6 色のカラーパレットと 3 つのレイアウトモード。ピン留めしたノートは次回起動時に自動で復元され、アプリを終了しても作業状態を失いません。",
    "f.float.li1": "<b>フリー</b> —— 画面上の好きな位置に配置。",
    "f.float.li2": "<b>スタック</b> —— 階段状に重ねて表示。選んだノートが最前面・最下部へスライドします。",
    "f.float.li3": "<b>タイル</b> —— 自動でグリッド状に整列。ドラッグするだけで並び替え可能。",
    "f.float.li4": "常に最前面表示（メニューバーまたはグローバルショートカットで切替）、ダブルクリックで折りたたみ、非アクティブ時の半透明化。",

    "f.tile.title": "整列、並び替え、ひと目で把握",
    "f.tile.body": "タイルモードは開いているすべてのノートを自動でグリッドに並べます。1 枚ドラッグすれば残りが自動で再配置され、ボード全体をひと目で見渡せます。",

    "f.menu.title": "すべての操作をワンクリックで",
    "f.menu.body": "Perch はメニューバーに常駐し、Dock アイコンも不要なメニューバー表示もありません。新規ノート、最近のノート、一括表示／非表示、管理ウィンドウ、レイアウト、設定にすぐアクセスできます。",
    "f.menu.li1": "最近のノートをメニュー内に一覧表示 —— クリックですぐ開けます。",
    "f.menu.li2": "<b>すべてのメモを表示／隠す</b>で作業中の付箋を一括で出し入れ。",
    "f.menu.li3": "100% ネイティブの AppKit + SwiftUI —— 軽量・高速で Electron 不使用。",

    "f.capture.title": "どこからでもクイックキャプチャ",
    "f.capture.body": "グローバルショートカット（初期値 ⌘⇧N、自由にカスタマイズ可能）でどのアプリからでも入力ウィンドウを呼び出せます。アクセシビリティ API で選択テキストを取り込むことも、クリップボードや白紙から始めることもできます。",
    "f.capture.li1": "<b>アクセシビリティ + ホワイトリスト</b> —— 最前面アプリの選択テキストをバンドル ID ごとに取得。",
    "f.capture.li2": "<b>クリップボードのみ</b> —— アクセシビリティを使わずクリップボード内容を自動入力。",
    "f.capture.li3": "<b>無効</b> —— ひらめきをすぐ書き留められる空白ウィンドウを開きます。",

    "f.md.title": "リアルタイム Markdown エディタ",
    "f.md.body": "入力と同時にインラインで Markdown を描画 —— モード切替も編集用のダブルクリックも不要で、見る画面そのまま編集できます。プレーンテキストでも違和感なく使えます。",
    "f.md.li1": "<b>WYSIWYG</b> —— 見出し、太字、リスト、引用を入力しながらリアルタイム表示。",
    "f.md.li2": "コードブロックのシンタックスハイライト、インライン画像、LaTeX 数式に対応。",
    "f.md.li3": "<b>タスクリスト</b> —— <code>- [ ]</code> チェックボックスと、タイトルバー上の進捗リング。",
    "f.md.li4": "グローバルフォントサイズ（12–24）をすべてのウィンドウに即時反映。",

    "g.manager.title": "管理ウィンドウ",
    "g.manager.body": "ネイティブなサイドバーでグループ、未分類、アーカイブ、ゴミ箱を整理。ドラッグでグループ移動、全文検索、右クリックでの名前変更・移動、複数選択の一括操作に対応。",

    "g.tasks.title": "すべてのタスクをひとまとめに",
    "g.tasks.body": "全ノートから未完了のタスクを集約し、ノートごとに一覧表示します。チェックを入れると元のノートへ即座に反映され、開いている付箋もリアルタイム更新。サブタスクが残っている親タスクは文脈を保つため表示され続けます。",

    "g.trash.title": "ソフト削除とゴミ箱",
    "g.trash.body": "削除したノートはゴミ箱へ移動します。指定日数（初期値 30 日、7–365 日で設定可能）を過ぎた項目は起動時に自動削除 —— macOS のメモやメールと同じ感覚です。",

    "g.io.title": "インポート・エクスポート・バックアップ",
    "g.io.body": "単体・一括の Markdown エクスポートに加え、ライブラリ全体の SQLite / Markdown エクスポートとインポートに対応。UUID で重複をスキップするため安全に復元できます。",

    "g.icloud.title": "任意で使える iCloud フォルダ同期",
    "g.icloud.body": "初期設定ではオフ。オンにすると iCloud Drive のフォルダ経由で複数の Mac 間にノート・グループ・画像を同期できます。Dropbox や Syncthing などの同期フォルダにも対応します。",

    "g.l10n.title": "多言語対応",
    "g.l10n.body": "英語・簡体字中国語・日本語を内蔵。システム言語に自動追従するほか、「設定 → 一般」から手動で切り替えられます。",

    "g.safety.title": "データ安全を最優先",
    "g.safety.body": "データベースの読み込みに失敗しても無断で消去しません。sqlite / shm / wal 一式をデスクトップにバックアップし、通知してから終了します。",

    "g.oss.title": "無料・オープンソース",
    "g.oss.body": "署名・公証済みの完全オープンソース。Sparkle による自動アップデートに対応。macOS 15+。",

    "dl.title": "Perch を入手",
    "dl.body": "無料・オープンソース。署名・公証済みビルドをダウンロードすれば、以降は自動でアップデートされます。",
    "dl.all": "すべてのリリース",
    "dl.sponsor": "開発を支援する："
  };

  var TITLES = {
    en: "Perch — Native macOS sticky notes",
    zh: "Perch — macOS 原生便签",
    ja: "Perch — macOS ネイティブ付箋アプリ"
  };
  var HTML_LANG = { en: "en", zh: "zh-CN", ja: "ja" };
  var DICTS = { zh: ZH, ja: JA };
  var KEYS = Object.keys(ZH);
  var EN = {};
  var nodesByKey = {};

  // Index every [data-i18n] node and snapshot the baked-in English.
  document.querySelectorAll("[data-i18n]").forEach(function (el) {
    var k = el.getAttribute("data-i18n");
    (nodesByKey[k] = nodesByKey[k] || []).push(el);
    if (!(k in EN)) EN[k] = el.innerHTML;
  });

  function apply(lang) {
    if (lang !== "zh" && lang !== "ja") lang = "en";
    var dict = DICTS[lang] || EN;
    KEYS.concat(Object.keys(EN)).forEach(function (k) {
      var val = dict[k];
      if (val == null) val = EN[k];
      (nodesByKey[k] || []).forEach(function (el) { el.innerHTML = val; });
    });
    document.documentElement.lang = HTML_LANG[lang] || "en";
    document.documentElement.setAttribute("data-lang", lang);
    if (TITLES[lang]) document.title = TITLES[lang];
    document.querySelectorAll("#langSwitch button[data-set-lang]").forEach(function (btn) {
      var active = btn.getAttribute("data-set-lang") === lang;
      btn.classList.toggle("active", active);
      btn.setAttribute("aria-pressed", active ? "true" : "false");
    });
    try { localStorage.setItem("noticky-lang", lang); } catch (e) {}
  }

  function initialLang() {
    var param = "";
    try { param = new URLSearchParams(location.search).get("lang") || ""; } catch (e) {}
    param = param.toLowerCase();
    if (param === "ja" || param === "zh" || param === "en") return param;
    var saved;
    try { saved = localStorage.getItem("noticky-lang"); } catch (e) {}
    if (saved === "ja" || saved === "zh" || saved === "en") return saved;
    var nav = (navigator.language || "").toLowerCase();
    if (nav.indexOf("ja") === 0) return "ja";
    if (nav.indexOf("zh") === 0) return "zh";
    return "en";
  }

  apply(initialLang());

  document.querySelectorAll("#langSwitch button[data-set-lang]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      apply(btn.getAttribute("data-set-lang"));
    });
  });

  // ---- Resolve the latest release: real .dmg URL + version label. ----
  fetch("https://api.github.com/repos/xVanTuring/Perch/releases/latest", {
    headers: { "Accept": "application/vnd.github+json" }
  })
    .then(function (r) { return r.ok ? r.json() : Promise.reject(r.status); })
    .then(function (rel) {
      var tag = rel.tag_name || "";
      var dmg = (rel.assets || []).filter(function (a) {
        return /\.dmg$/i.test(a.name);
      })[0];
      var url = dmg ? dmg.browser_download_url : rel.html_url;
      ["downloadBtn", "downloadBtn2"].forEach(function (id) {
        var el = document.getElementById(id);
        if (el && url) el.setAttribute("href", url);
      });
      if (tag) {
        ["dlVersion", "dlVersion2"].forEach(function (id) {
          var el = document.getElementById(id);
          if (el) el.textContent = tag;
        });
      }
    })
    .catch(function () { /* keep the static releases/latest fallback href */ });
})();
