import AppKit
import CoreData
import MarkdownEngineNative

/// 编辑器取图(引擎 markdown-engine-native 的 `MDImageLoader.resolve`)。两种来源:
/// - `![[名称|UUID]]`:按 UUID 到 `NoteImageStore` 找图片(粘贴 / 拖入时存进去的,
///   或者从其他设备同步下来的),写成缓存目录里的文件交给引擎读。
/// - `![alt](https://…)`:原样返回网址,引擎自己下载。
///
/// 引擎开着 `wikiEmbedsAreImages`(v0.32.0 起,见 `NoteEditorLook.configure`)时,交给 `resolve`
/// 的是去掉宽度后的 `名称|UUID`;同名不同 UUID 的是两张图。
///
/// 同步来的图片记录可能晚于便签正文到达(引擎先问到、找不到、画成占位)。每个编辑器记着
/// 引擎问过哪些 UUID、用的什么地址;有新的 NoteImage 合并进来时,只让问过这些 UUID 的编辑器
/// 重新取这几张(`MDImageLoader.reload`),别的图片不动。没问过的不用管:还没显示,排版到时自然会来问。
final class NoteImageProvider {
    static let shared = NoteImageProvider(store: .shared)

    private let store: NoteImageStore
    private var mergeObserver: NSObjectProtocol?
    /// 开着的编辑器 → 引擎问过的图片(UUID → 地址)。同一个 UUID 可能用不同名称写了几次,所以值是数组。
    private let asked = NSMapTable<MarkdownEditorView, AskedSources>.weakToStrongObjects()

    private final class AskedSources {
        var byID: [UUID: Set<String>] = [:]
    }

    /// Core Data 里的图片写成文件的地方。引擎按文件读(只读文件头就能排版,真正画的时候才解码),
    /// 文件名是 UUID,内容不会变,写过一次就一直能用;缓存被系统清掉了下次再写。
    static var cacheDirectory: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("tech.xvanturing.Perch/NoteImages", isDirectory: true)
    }

    init(store: NoteImageStore) {
        self.store = store
        // CloudKit / 同步导入在后台 context 里写入,合并进 viewContext 时会发这个通知。
        // 只关心有没有新的 NoteImage 记录:有的话,之前找不到图的便签现在可能找得到了。
        mergeObserver = NotificationCenter.default.addObserver(
            forName: NSManagedObjectContext.didMergeChangesObjectIDsNotification,
            object: store.context,
            queue: .main
        ) { [weak self] note in
            let inserted = note.userInfo?[NSInsertedObjectIDsKey] as? Set<NSManagedObjectID> ?? []
            let images = inserted.filter { $0.entity.name == "NoteImage" }
            guard !images.isEmpty else { return }
            MainActor.assumeIsolated { self?.reload(images) }
        }
    }

    deinit {
        if let mergeObserver { NotificationCenter.default.removeObserver(mergeObserver) }
    }

    /// 给一个编辑器配上取图。
    @MainActor
    func attach(to editor: MarkdownEditorView) {
        let loader = MDImageLoader(engine: editor.engine)
        let log = AskedSources()
        loader.resolve = { [weak self] source, _ in
            if let id = Self.imageID(in: source) { log.byID[id, default: []].insert(source) }
            return self?.resolve(source)
        }
        editor.images = loader
        asked.setObject(log, forKey: editor)
    }

    /// 新到的图片记录:问过它们的编辑器重新取这几张。
    @MainActor
    private func reload(_ objectIDs: Set<NSManagedObjectID>) {
        let ids = Set(objectIDs.compactMap { (try? store.context.existingObject(with: $0) as? NoteImage)?.id })
        guard !ids.isEmpty, let editors = asked.keyEnumerator().allObjects as? [MarkdownEditorView] else { return }
        for editor in editors {
            guard let log = asked.object(forKey: editor) else { continue }
            let sources = ids.flatMap { log.byID[$0] ?? [] }
            guard !sources.isEmpty else { continue }
            editor.images?.reload(sources)
            editor.refresh()
        }
    }

    /// 引擎交来的图片地址 → 文件或网址;nil = 找不到(画成占位)。
    func resolve(_ source: String) -> URL? {
        let trimmed = source.trimmingCharacters(in: .whitespaces)
        if let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(),
           scheme == "https" || scheme == "http" {
            return url
        }
        guard let id = Self.imageID(in: trimmed) else { return nil }
        return fileURL(for: id)
    }

    /// `名称|UUID` 里的 UUID(引擎已经去掉了宽度;多给一段也认)。名称里不会有 `|`
    /// (存的时候换成了 `-`,见 `NoteImageStore`),所以从第二段起找第一个像 UUID 的。
    static func imageID(in source: String) -> UUID? {
        source.split(separator: "|", omittingEmptySubsequences: false)
            .dropFirst()
            .lazy
            .compactMap { UUID(uuidString: $0.trimmingCharacters(in: .whitespaces)) }
            .first
    }

    /// 这次运行里已经写好的文件。
    private var written: [UUID: URL] = [:]

    private func fileURL(for id: UUID) -> URL? {
        let fm = FileManager.default
        if let known = written[id], fm.fileExists(atPath: known.path) { return known }
        guard let (data, ext) = store.data(for: id) else { return nil }
        let dir = Self.cacheDirectory
        let url = dir.appendingPathComponent(id.uuidString).appendingPathExtension(ext.isEmpty ? "png" : ext)
        if !fm.fileExists(atPath: url.path) {
            do {
                try fm.createDirectory(at: dir, withIntermediateDirectories: true)
                try data.write(to: url, options: .atomic)
            } catch {
                NSLog("Perch image cache write failed (\(id)): \(error)")
                return nil
            }
        }
        written[id] = url
        return url
    }
}
