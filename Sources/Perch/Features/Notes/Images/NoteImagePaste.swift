import AppKit
import MarkdownEngineNative
import UniformTypeIdentifiers

/// 粘贴 / 拖进来的图片 → 便签正文里的 `![[名称|UUID]]`。
///
/// 给引擎的 `onPasteImageMarkdown` 用:引擎已经分辨好了「这次是不是图片」(Finder 里的图片文件;
/// 截图、浏览器「拷贝图片」这种只有位图、没有文字的;Word / Excel 这种文字旁边带一张图的按文字粘贴),
/// 这里只负责存进图片库、返回要插入的文本;返回 nil 时这张图不插入。
///
/// `ownerNoteID` 是正在编辑的便签 id,记在图片上,便签被永久删除时用来清理图片。
enum NoteImagePaste {
    static func embed(
        _ image: MDPastedImage, ownerNoteID: UUID?, store: NoteImageStore = .shared
    ) -> String? {
        do {
            let stored: NoteImageStore.StoredImage
            if let url = image.fileURL {
                stored = try store.importFile(url, ownerNoteID: ownerNoteID)
            } else if let data = image.data {
                let ext = image.fileExtension.isEmpty ? "png" : image.fileExtension
                stored = try store.importImageData(
                    data, fileExtension: ext,
                    name: NoteImageStore.defaultName(for: Date(), fileExtension: ext),
                    ownerNoteID: ownerNoteID
                )
            } else {
                return nil
            }
            return markdown(name: stored.displayName, id: stored.id)
        } catch {
            NSLog("Perch image paste failed: \(error)")
            NSSound.beep()
            return nil
        }
    }

    /// 正文里那一行图片引用 `![[名称|UUID]]`。图片面板放回引用时也走这里,
    /// 免得两处各拼各的。名称里的 `|` `[` `]` 和换行在存的时候已经换掉了(见 NoteImageStore)。
    static func markdown(name: String, id: UUID) -> String {
        "![[\(name)|\(id.uuidString)]]"
    }
}
