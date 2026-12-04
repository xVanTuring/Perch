import AppKit
import SwiftUI
import Observation
import MarkdownEngineNative

/// 笔记内查找(⌘F)。匹配、高亮、选中当前匹配都是引擎做的(markdown-engine-native 的
/// `engine.find` / `findNext` / `findStatus`),这里只管查找栏的状态。
///
/// 引擎按**显示出来的文字**找:跨格式的词组也找得到(`hello **world**` 搜 "hello world"),
/// 隐藏的标记、链接网址不算命中,所以每个匹配都画得出高亮;收起的内容里有匹配时引擎自己展开。
/// 正文改了引擎自己重新匹配(不动光标),这里只刷新命中数。
///
/// `@Observable` 而不是 `ObservableObject`:`MarkdownEngineNoteEditor` 的 body 不读这里
/// 的属性,查找栏里打字就只刷新查找栏,不会让编辑器走 updateNSView。
///
/// 放在 `@State` 里,而 SwiftUI 每次重建 struct 都会临时构造一个再丢弃,所以 `init` 里
/// 不能有副作用,登记在 `attach(to:)`。
@Observable
final class NoteFindController {
    var isVisible = false
    private(set) var query = ""
    /// nil = 没有可显示的结果(还没搜)。
    private(set) var matchCount: Int?
    /// 当前匹配是第几个;光标不在任何一个匹配上时为 nil。
    private(set) var currentIndex: Int?
    /// 每次 +1 就让查找框抢一次焦点并全选。
    private(set) var focusRequest = 0

    @ObservationIgnored private weak var editor: MarkdownEditorView?

    /// 活着的查找控制器。⌘F 来自主菜单,靠这张表找到 key window 里的那个编辑器。
    private static let live = NSHashTable<NoteFindController>.weakObjects()

    /// key window 里的查找控制器。没有编辑器时为 nil:便签折叠着、管理窗口多选或
    /// 在回收站视图、设置窗口等。
    static var forKeyWindow: NoteFindController? {
        guard let key = NSApp.keyWindow else { return nil }
        return live.allObjects.first { $0.editor?.window === key }
    }

    /// 编辑器建好时调。同一条便签可以同时开在浮窗和管理窗口,每个编辑器一个控制器。
    func attach(to editor: MarkdownEditorView) {
        self.editor = editor
        Self.live.add(self)
    }

    // MARK: 动作

    /// 编辑器里按的 ⌘F / ⌘G / ⇧⌘G / ⌘E(引擎的 `onFind`)。
    func handle(_ action: MDFindAction) {
        switch action {
        case .show: show()
        case .next: stepOrShow(1)
        case .previous: stepOrShow(-1)
        case .useSelection:
            guard let selected = singleLineSelection() else { return }
            query = selected
            isVisible = true
            search()
        }
    }

    func show() {
        if !isVisible, let selected = singleLineSelection() {
            query = selected
        }
        isVisible = true
        focusRequest &+= 1
        if !query.isEmpty { search() }
    }

    /// 关掉查找栏,光标留在当前匹配上(引擎选中着它),接着打字就是在那里改。
    func close() {
        guard isVisible else { return }
        isVisible = false
        matchCount = nil
        currentIndex = nil
        guard let editor else { return }
        editor.engine.findClear()
        editor.engineDidChange(scroll: false)
        editor.window?.makeFirstResponder(editor)
    }

    func setQuery(_ text: String) {
        guard text != query else { return }
        query = text
        if text.isEmpty {
            matchCount = nil
            currentIndex = nil
            guard let editor else { return }
            editor.engine.findClear()
            editor.engineDidChange(scroll: false)
        } else {
            search()
        }
    }

    /// 上一个 / 下一个,到头绕回。
    func step(_ delta: Int) {
        guard !query.isEmpty, let editor else { return }
        guard matchCount != nil else { return search() }
        if editor.engine.findNext(backwards: delta < 0) {
            editor.engineDidChange(scroll: true)
        }
        refreshStatus()
    }

    /// ⌘G / ⌘⇧G。查找栏关着时先打开,用上一次的查询词。
    func stepOrShow(_ delta: Int) {
        if isVisible { step(delta) } else { show() }
    }

    /// 正文变了:手动打字、同步、MCP 都走这里。引擎已经按新正文重新匹配过,只刷新命中数。
    func noteTextChanged() {
        guard isVisible, matchCount != nil else { return }
        refreshStatus()
    }

    /// 从光标往后找,选中第一个并滚过去,所有匹配都画上底色。不分大小写。
    private func search() {
        guard let editor else { return }
        editor.engine.find(query, caseSensitive: false)
        editor.engineDidChange(scroll: true)
        refreshStatus()
    }

    private func refreshStatus() {
        guard let status = editor?.engine.findStatus else { return }
        matchCount = status.count
        currentIndex = status.current
    }

    /// 选中的显示文字(不带隐藏的标记,否则找不到);跨行的不算,查找框放不下。
    private func singleLineSelection() -> String? {
        guard let editor, editor.selectedRange().length > 0 else { return nil }
        let selected = editor.engine.selectedShownText
        guard !selected.isEmpty, !selected.contains(where: \.isNewline) else { return nil }
        return selected
    }

    // MARK: 高亮颜色

    /// 匹配的底色:半透明的文字色,在 7 种便签底色、深浅色下都看得见,也不会和
    /// `==高亮==` 的橙色混淆。引擎默认的琥珀色放在黄便签上几乎看不见。
    /// 当前匹配是选中状态,画的是选区颜色。
    static let matchColor = NSColor.labelColor.withAlphaComponent(0.18)
}

/// 查找栏。关着时不占位置,开着时排在编辑器上方,挤开正文而不是盖住它 —— 盖住的话
/// 滚到顶部的匹配会被挡住。
struct NoteFindBar: View {
    let find: NoteFindController
    @ObservedObject private var loc = LocalizationManager.shared

    private var status: String? {
        guard let count = find.matchCount else { return nil }
        guard count > 0 else { return L.t(.findNoResults) }
        return find.currentIndex.map { "\($0 + 1)/\(count)" } ?? "\(count)"
    }

    var body: some View {
        if find.isVisible {
            HStack(spacing: 2) {
                Spacer(minLength: 0)
                NoteFindField(find: find, query: find.query, focusRequest: find.focusRequest)
                    .frame(minWidth: 60, maxWidth: 240)
                if let status {
                    Text(status)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 4)
                }
                button("chevron.up", L.t(.menuFindPrevious)) { find.step(-1) }
                    .disabled(find.query.isEmpty)
                button("chevron.down", L.t(.menuFindNext)) { find.step(1) }
                    .disabled(find.query.isEmpty)
                button("xmark", L.t(.findClose)) { find.close() }
            }
            .padding(.bottom, 4)
        }
    }

    private func button(_ symbol: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .help(title)
        .accessibilityLabel(title)
    }
}

/// 查找框。用 AppKit 而不是 SwiftUI `TextField`:要分辨 Return / ⇧Return / Esc,还要判断
/// 输入法是否正在组字,这些只有字段编辑器(field editor)这一层拿得到。
private struct NoteFindField: NSViewRepresentable {
    let find: NoteFindController
    let query: String
    let focusRequest: Int

    func makeCoordinator() -> Coordinator { Coordinator(find: find) }

    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.controlSize = .small
        field.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        field.delegate = context.coordinator
        // 栏上已经有关闭按钮,框里再来一个 × 容易点错。
        (field.cell as? NSSearchFieldCell)?.cancelButtonCell = nil
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        field.placeholderString = L.t(.findPlaceholder)
        let composing = (field.currentEditor() as? NSTextView)?.hasMarkedText() == true
        if !composing, field.stringValue != query { field.stringValue = query }

        guard context.coordinator.focusRequest != focusRequest else { return }
        context.coordinator.focusRequest = focusRequest
        // 刚创建时还没进窗口,等这一轮布局结束再抢焦点。
        DispatchQueue.main.async { [weak field] in
            guard let field else { return }
            field.window?.makeFirstResponder(field)
            field.selectText(nil)
        }
    }

    final class Coordinator: NSObject, NSSearchFieldDelegate {
        let find: NoteFindController
        var focusRequest: Int?

        init(find: NoteFindController) {
            self.find = find
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSSearchField else { return }
            // 拼音还没上屏时不搜,否则这串字母也算查询词。上屏后这里会再来一次。
            if (field.currentEditor() as? NSTextView)?.hasMarkedText() == true { return }
            find.setQuery(field.stringValue)
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.insertNewline(_:)):
                find.step(NSApp.currentEvent?.modifierFlags.contains(.shift) == true ? -1 : 1)
                return true
            case #selector(NSResponder.cancelOperation(_:)):
                find.close()
                return true
            default:
                return false
            }
        }
    }
}
