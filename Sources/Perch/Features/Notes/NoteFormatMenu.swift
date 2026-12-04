import AppKit
import MarkdownEngineNative

/// 便签编辑器的右键「格式」菜单:Format(加粗 / 斜体 / 高亮)、Heading(H1–H3)、
/// Lists(无序 / 有序)。
///
/// 引擎(markdown-engine-native)没有这些格式命令,这里直接改 Markdown 原文:
/// 用 `MarkdownEditorView.replace(_:with:)` 换掉一段(一步撤销),再把选区放回去。
/// 菜单经引擎的 `menuCustomizer` 加进它自己的右键菜单。
enum NoteFormatMenu {
    /// 把 Format / Heading / Lists 插在引擎菜单里剪贴板那一组(剪切 / 拷贝 / 粘贴)之后。
    /// 只读时引擎的菜单里没有「粘贴」,也就不加 —— 格式化对只读内容没有意义。
    static func decorate(_ menu: NSMenu, editor: MarkdownEditorView) -> NSMenu {
        guard editor.engine.isEditable,
              let pasteIndex = menu.items.firstIndex(where: { $0.action == NSSelectorFromString("paste:") })
        else { return menu }

        let items: [NSMenuItem] = [
            .separator(),
            submenu(L.t(.editorFormat), [
                item(L.t(.editorBold), editor) { toggleWrap("**", in: $0) },
                item(L.t(.editorItalic), editor) { toggleWrap("*", in: $0) },
                item(L.t(.editorHighlight), editor) { toggleWrap("==", in: $0) },
            ]),
            submenu(L.t(.editorHeading), (1...3).map { level in
                item("H\(level)", editor) { toggleHeading(level, in: $0) }
            }),
            submenu(L.t(.editorLists), [
                item(L.t(.editorBullet), editor) { toggleList(numbered: false, in: $0) },
                item(L.t(.editorNumbered), editor) { toggleList(numbered: true, in: $0) },
            ]),
        ]
        for (offset, entry) in items.enumerated() {
            menu.insertItem(entry, at: pasteIndex + 1 + offset)
        }
        return menu
    }

    // MARK: 格式动作

    /// 选中的文字两边加上 / 去掉 `marker`。选区本身带着标记(`**粗**` 整个选中)或者
    /// 标记紧贴在选区外面时去掉,否则加上;没有选中文字时插入一对标记,光标放中间。
    static func toggleWrap(_ marker: String, in editor: MarkdownEditorView) {
        let text = editor.text as NSString
        let sel = editor.selectedRange()
        let m = (marker as NSString).length
        let selected = text.substring(with: sel)

        // 选区里就带着标记
        if sel.length >= 2 * m, selected.hasPrefix(marker), selected.hasSuffix(marker),
           !isLongerRun(of: marker, in: text, at: sel.location) {
            let inner = (selected as NSString).substring(with: NSRange(location: m, length: sel.length - 2 * m))
            editor.replace(sel, with: inner)
            editor.select(NSRange(location: sel.location, length: (inner as NSString).length))
            return
        }
        // 标记紧贴在选区外面
        if sel.location >= m, NSMaxRange(sel) + m <= text.length,
           text.substring(with: NSRange(location: sel.location - m, length: m)) == marker,
           text.substring(with: NSRange(location: NSMaxRange(sel), length: m)) == marker,
           !isLongerRun(of: marker, in: text, at: sel.location - m) {
            let outer = NSRange(location: sel.location - m, length: sel.length + 2 * m)
            editor.replace(outer, with: selected)
            editor.select(NSRange(location: outer.location, length: sel.length))
            return
        }
        editor.replace(sel, with: marker + selected + marker)
        editor.select(NSRange(location: sel.location + m, length: sel.length))
    }

    /// `*` 斜体不要误认 `**` 粗体的一半:`location` 处的开头标记前后再挨着一个同样的字符时不算。
    private static func isLongerRun(of marker: String, in text: NSString, at location: Int) -> Bool {
        guard marker.count == 1 else { return false }
        let ch = (marker as NSString).character(at: 0)
        let before = location - 1, after = location + 1
        if before >= 0, text.character(at: before) == ch { return true }
        if after < text.length, text.character(at: after) == ch { return true }
        return false
    }

    /// 选区所在的每一行设成 `level` 级标题;都已经是这一级时去掉标题。
    static func toggleHeading(_ level: Int, in editor: MarkdownEditorView) {
        let prefix = String(repeating: "#", count: level) + " "
        rewriteLines(in: editor) { lines in
            let allAtLevel = lines.allSatisfy { $0.hasPrefix(prefix) }
            return lines.map { line in
                let body = stripping(headingFrom: line)
                return allAtLevel ? body : prefix + body
            }
        }
    }

    /// 选区所在的每一行变成无序 / 有序列表项;都已经是这种列表时去掉列表标记。
    /// 缩进保留(嵌套列表照样能切换)。
    static func toggleList(numbered: Bool, in editor: MarkdownEditorView) {
        rewriteLines(in: editor) { lines in
            let parsed = lines.map(splitListMarker)
            let allSame = parsed.allSatisfy { $0.kind == (numbered ? .numbered : .bullet) }
            var number = 0
            return parsed.map { item in
                guard !allSame else { return item.indent + item.body }
                number += 1
                return item.indent + (numbered ? "\(number). " : "- ") + item.body
            }
        }
    }

    // MARK: 按行改写

    /// 把选区所在的整行(们)交给 `transform` 改写,一次替换,改完选中这几行。
    private static func rewriteLines(in editor: MarkdownEditorView, _ transform: ([String]) -> [String]) {
        let text = editor.text as NSString
        var range = text.lineRange(for: editor.selectedRange())
        // 不带最后的换行:替换时保留它,选区也不跨到下一行
        let block = text.substring(with: range)
        let trailingNewline = block.hasSuffix("\n")
        if trailingNewline { range.length -= 1 }
        let lines = text.substring(with: range).components(separatedBy: "\n")
        let rewritten = transform(lines).joined(separator: "\n")
        editor.replace(range, with: rewritten)
        editor.select(NSRange(location: range.location, length: (rewritten as NSString).length))
    }

    private static func stripping(headingFrom line: String) -> String {
        guard let match = line.range(of: "^#{1,6}[ \\t]+", options: .regularExpression) else { return line }
        return String(line[match.upperBound...])
    }

    private enum ListKind { case none, bullet, numbered }

    private static func splitListMarker(_ line: String) -> (indent: String, kind: ListKind, body: String) {
        let indentEnd = line.firstIndex(where: { $0 != " " && $0 != "\t" }) ?? line.endIndex
        let indent = String(line[..<indentEnd])
        let rest = String(line[indentEnd...])
        if let m = rest.range(of: "^[-*+][ \\t]+", options: .regularExpression) {
            return (indent, .bullet, String(rest[m.upperBound...]))
        }
        if let m = rest.range(of: "^[0-9]+[.)][ \\t]+", options: .regularExpression) {
            return (indent, .numbered, String(rest[m.upperBound...]))
        }
        return (indent, .none, rest)
    }

    // MARK: 菜单项

    private static func item(
        _ title: String, _ editor: MarkdownEditorView, _ action: @escaping (MarkdownEditorView) -> Void
    ) -> NSMenuItem {
        ActionMenuItem(title: title) { [weak editor] in
            guard let editor else { return }
            action(editor)
        }
    }

    private static func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu(title: title)
        items.forEach(menu.addItem)
        parent.submenu = menu
        return parent
    }
}

/// 带闭包的菜单项。`NSMenuItem.target` 是弱引用,让菜单项自己当自己的
/// target,生命周期就跟着菜单走,不需要另外持有。
final class ActionMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(title: String, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(fire), keyEquivalent: "")
        target = self
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    @objc private func fire() {
        handler()
    }
}
