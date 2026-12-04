import AppKit
import MarkdownEngineNative
import UniformTypeIdentifiers

/// 在便签里的图片上右键:「拷贝图片」,把图片本身放进剪贴板(贴进预览、聊天软件、别的便签)。
///
/// 菜单经引擎的 `menuCustomizer` 加,只在点中图片时出现,放在菜单最上面。
enum NoteImageMenu {
    static func decorate(_ menu: NSMenu, editor: MarkdownEditorView, at point: CGPoint) -> NSMenu {
        guard let hit = editor.engine.image(at: point) else { return menu }
        let id = hit.id
        let item = ActionMenuItem(title: L.t(.editorCopyImage)) { [weak editor] in
            guard let editor else { return }
            copy(id, from: editor)
        }
        menu.insertItem(.separator(), at: 0)
        menu.insertItem(item, at: 0)
        return menu
    }

    /// Perch 自己存的图(`名称|UUID`)拷原始字节,格式不变、GIF 还会动;另附一份 TIFF,
    /// 只认通用位图的 App 也贴得进去。网络图片拷引擎读到的原图。
    static func copy(_ id: UInt32, from editor: MarkdownEditorView, store: NoteImageStore = .shared) {
        let pasteboard = NSPasteboard.general
        if let source = editor.engine.imageSource(id),
           let uuid = NoteImageProvider.imageID(in: source),
           let (data, ext) = store.data(for: uuid),
           let image = NSImage(data: data) {
            pasteboard.clearContents()
            pasteboard.writeObjects([image])
            if let type = UTType(filenameExtension: ext.isEmpty ? "png" : ext), type != .tiff {
                let flavor = NSPasteboard.PasteboardType(type.identifier)
                pasteboard.addTypes([flavor], owner: nil)
                pasteboard.setData(data, forType: flavor)
            }
            return
        }
        guard let image = editor.images?.viewerImage(id) else {
            NSSound.beep()
            return
        }
        pasteboard.clearContents()
        pasteboard.writeObjects([image])
    }
}
