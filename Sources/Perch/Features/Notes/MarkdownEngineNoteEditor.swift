import SwiftUI
import AppKit
import MarkdownEngineNative

/// 所见即所得的 Markdown 编辑器 —— 全 app 唯一的便签编辑器(浮窗 + 管理窗口详情都用它)。
///
/// 引擎是自家的 markdown-engine-native(Rust 核心 + AppKit 视图的 Swift 包 `MarkdownEngineNative`,
/// 版本钉在 `scripts/build-mdcore.sh`)。光标所在的结构显示 Markdown 标记,其余隐藏;代码着色、
/// 公式、表格编辑、查找都在引擎里。这里只是 SwiftUI 外壳:正文双向同步、字号、颜色、
/// 右键「格式」菜单、图片、⌘F 查找栏。
struct MarkdownEngineNoteEditor: View {
    @Binding var text: String
    /// 便签 id(UUID 字符串)。粘贴的图片记在这条便签名下,便签被永久删除时据此清理。
    let documentId: String
    /// 编辑器建好后直接把光标放进去(新建的空笔记)。只在建视图时看一次。
    var autoFocus = false
    var onFocused: () -> Void = {}

    /// 跟 Settings → 便签的字号同步;改设置时已打开的编辑器经 updateNSView 当场换。
    @AppStorage(SettingsKey.noteFontSize) private var noteFontSize: Int = 14

    /// ⌘F 查找。body 不读它的属性,所以查找栏的变化不会重算这里,见 NoteFindController。
    @State private var find = NoteFindController()

    var body: some View {
        VStack(spacing: 0) {
            NoteFindBar(find: find)
            NoteEditorView(
                text: $text,
                ownerNoteID: UUID(uuidString: documentId),
                fontSize: CGFloat(noteFontSize),
                find: find,
                autoFocus: autoFocus,
                onFocused: onFocused
            )
        }
    }
}

/// 引擎的编辑视图(`MarkdownEditorView`,放在它自己的滚动视图里)。
private struct NoteEditorView: NSViewRepresentable {
    @Binding var text: String
    let ownerNoteID: UUID?
    let fontSize: CGFloat
    let find: NoteFindController
    let autoFocus: Bool
    let onFocused: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    func makeNSView(context: Context) -> NSScrollView {
        NoteEditorLook.installStrings()
        let appearance = NSApp.effectiveAppearance
        let engine = MDEngine(dark: NoteEditorLook.isDark(appearance), baseSize: Float(fontSize))
        NoteEditorLook.configure(engine)
        NoteEditorLook.applyColors(engine, appearance: appearance, fontSize: fontSize)
        let editor = MarkdownEditorView(engine: engine)
        let coordinator = context.coordinator
        coordinator.editor = editor
        coordinator.fontSize = fontSize

        NoteImageProvider.shared.attach(to: editor)
        let owner = ownerNoteID
        editor.onPasteImageMarkdown = { NoteImagePaste.embed($0, ownerNoteID: owner) }
        editor.onTextChange = { [weak coordinator] text in coordinator?.editorChanged(text) }
        editor.onAppearanceChange = { [weak coordinator] view in
            NoteEditorLook.applyColors(view.engine, appearance: view.effectiveAppearance,
                                       fontSize: coordinator?.fontSize ?? CGFloat(view.engine.baseSize))
            view.refresh()
        }
        editor.menuCustomizer = { [weak editor] menu, context in
            guard let editor else { return menu }
            let formatted = NoteFormatMenu.decorate(menu, editor: editor)
            return NoteImageMenu.decorate(formatted, editor: editor, at: context.point)
        }
        let find = self.find
        editor.onFind = { [weak find] action in find?.handle(action) }
        find.attach(to: editor)

        let scroll = editor.makeScrollView()
        editor.setText(text)
        coordinator.lastText = text
        if autoFocus {
            // 刚创建时还没进窗口,等这一轮布局结束再抢焦点。
            DispatchQueue.main.async { [weak editor, onFocused] in
                guard let editor, let window = editor.window else { return }
                window.makeFirstResponder(editor)
                onFocused()
            }
        }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        let coordinator = context.coordinator
        // 每次都换成这一轮的 binding:SwiftUI 复用这个视图显示另一条便签时,回写不会落到旧便签上。
        coordinator.text = $text
        guard let editor = coordinator.editor else { return }

        if fontSize != coordinator.fontSize {
            coordinator.fontSize = fontSize
            NoteEditorLook.applyColors(editor.engine, appearance: editor.effectiveAppearance, fontSize: fontSize)
            editor.refresh()
        }
        // 正文从外面换了(同步、MCP、图片面板插入引用、另一个窗口里改了同一条)
        if text != coordinator.lastText, text != editor.text, !editor.hasMarkedText() {
            coordinator.replaceText(text, in: scroll)
            find.noteTextChanged()
        }
    }

    final class Coordinator {
        var text: Binding<String>
        weak var editor: MarkdownEditorView?
        var fontSize: CGFloat = 0
        /// 编辑器和 binding 最近一次对上的正文。binding 里的正文跟它不同 = 从外面换的。
        var lastText = ""

        init(text: Binding<String>) {
            self.text = text
        }

        /// 用户在编辑器里改了正文。输入法正在组字时(拼音还没上屏)不写回:
        /// 不然这串字母会存进 Core Data、显示到标题条上、被同步出去。上屏后引擎会再报一次。
        func editorChanged(_ newText: String) {
            guard editor?.hasMarkedText() != true else { return }
            lastText = newText
            if text.wrappedValue != newText { text.wrappedValue = newText }
        }

        /// 整篇换掉(引擎会清空撤销、滚回顶部):光标和滚动位置尽量留在原处。
        func replaceText(_ newText: String, in scroll: NSScrollView) {
            guard let editor else { return }
            lastText = newText
            let selection = editor.selectedRange()
            let clip = scroll.contentView
            let y = clip.bounds.origin.y
            editor.setText(newText)
            let length = (newText as NSString).length
            editor.select(NSRange(location: min(selection.location, length), length: 0), scrollToVisible: false)
            clip.scroll(to: NSPoint(x: 0, y: max(0, min(y, editor.frame.height - clip.bounds.height))))
            scroll.reflectScrolledClipView(clip)
        }
    }
}

/// 便签编辑器的外观和菜单文字。
enum NoteEditorLook {
    static func isDark(_ appearance: NSAppearance) -> Bool {
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    /// 不跟外观变的那部分:图片写法、页边、标题、列表缩进。要在 `setText` 之前调。
    static func configure(_ engine: MDEngine) {
        // Perch 的图片写成 `![[名称|UUID]]`(可带 `|宽度`),名称不一定有扩展名;Perch 没有笔记嵌入。
        // 开着时每个 `![[…]]` 都是图片,交给取图的地址是 `名称|UUID`(见 NoteImageProvider)。
        // 改这个开关会重新解析整篇,所以要在设正文之前设。
        engine.wikiEmbedsAreImages = true
        // 便签窗很窄,页边贴着 SwiftUI 外面的 padding 走(旧引擎的 NSTextView 也只有 5pt 行内边距)。
        // 左页边小于字号的 1.2 倍时引擎不画标题折叠的三角,便签里本来也用不上。
        engine.setPage(top: 2, left: 5, bottom: 10, right: 5)
        // 标题字号同引擎默认(和旧引擎一样);标题上方的空隙收小到旧引擎的样子,引擎默认是给整页文档定的。
        engine.setHeadingGaps([0.35, 0.30, 0.25, 0.20, 0.15, 0.10])
        // 列表每级缩进:默认值是给宽编辑器调的,便签窗里嵌套列表左边空白太大。
        engine.setThemeValue(.listIndent, 16)
    }

    /// 跟外观变的那部分:深浅调色板、字号、颜色。底色透明 —— 便签的底色由 SwiftUI 那层画
    /// (调色板色 + 毛玻璃)。深浅色变了、字号变了都要再调一次,然后 `refresh()`。
    ///
    /// 引擎的调色板是给白底 / 黑底整页文档定的:表头、代码块是不透明的灰,放在彩色便签上
    /// 是一块突兀的色块(深色外观下表头近乎黑色)。这些底色和线条一律换成半透明的文字色,
    /// 7 种便签底色、深浅色下都跟着底色走。
    static func applyColors(_ engine: MDEngine, appearance: NSAppearance, fontSize: CGFloat) {
        engine.setTheme(dark: isDark(appearance), baseSize: Float(fontSize))
        appearance.performAsCurrentDrawingAppearance {
            let ink = NSColor.labelColor
            engine.setThemeColor(.background, rgba: 0)
            engine.setThemeColor(.tableHeaderBackground, ink.withAlphaComponent(0.08))
            engine.setThemeColor(.codeBlockBackground, ink.withAlphaComponent(0.06))
            engine.setThemeColor(.tableBorder, ink.withAlphaComponent(0.2))
            engine.setThemeColor(.rule, ink.withAlphaComponent(0.2))
            engine.setThemeColor(.quoteBar, ink.withAlphaComponent(0.25))
            engine.setThemeColor(.muted, .secondaryLabelColor)
            engine.setThemeColor(.marker, .tertiaryLabelColor)
            engine.setThemeColor(.text, ink)
            engine.setThemeColor(.link, .linkColor)
            engine.setThemeColor(.accent, .controlAccentColor)
            engine.setThemeColor(.findBackground, NoteFindController.matchColor)
        }
    }

    /// 引擎右键菜单里的文字(剪切、表格操作、拼写建议……)跟 Perch 自己的语言设置走:
    /// Perch 的语言能在设置里切换,不跟系统,而引擎默认看 App 包的本地化(Perch.app 没有 .lproj)。
    /// 中文用引擎自带的那套,日文在这里补齐映射。建第一个编辑器前调一次。
    static func installStrings() { _ = stringsInstalled }
    private static let stringsInstalled: Void = {
        MDStrings.localize = { key in
            switch LocalizationManager.shared.effective {
            case .chinese:  return MDStrings.zhHans[key] ?? key
            case .japanese: return mdStringsJa[key] ?? key
            default:        return key
            }
        }
    }()

    private static let mdStringsJa: [String: String] = [
        "Properties": "プロパティ",
        "No Guesses Found": "修正候補がありません",
        "Ignore Spelling": "スペルを無視",
        "Learn Spelling": "スペルを学習",
        "Cut": "カット",
        "Copy": "コピー",
        "Paste": "ペースト",
        "Select All": "すべてを選択",
        "Table": "表",
        "Insert Row Above": "上に行を挿入",
        "Insert Row Below": "下に行を挿入",
        "Insert Column Left": "左に列を挿入",
        "Insert Column Right": "右に列を挿入",
        "Delete Row": "行を削除",
        "Delete Column": "列を削除",
        "Move Row Up": "行を上へ移動",
        "Move Row Down": "行を下へ移動",
        "Move Column Left": "列を左へ移動",
        "Move Column Right": "列を右へ移動",
        "Merge Right": "右と結合",
        "Merge Down": "下と結合",
        "Unmerge Cells": "セルの結合を解除",
        "Align Column": "列の配置",
        "Align Left": "左揃え",
        "Align Center": "中央揃え",
        "Align Right": "右揃え",
        "No Alignment": "配置なし",
        "Don't Wrap Column": "この列を折り返さない",
        "Hide": "隠す",
        "Unhide": "表示する",
        "Fold All": "すべて折りたたむ",
        "Unfold All": "すべて展開",
    ]
}
