import Foundation

/// 持久化管理器
/// 使用 JSON 文件存储剪贴板历史记录
final class PersistenceManager {
    static let shared = PersistenceManager()

    private let historyFileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private var saveWorkItem: DispatchWorkItem?

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("CopyMaster", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.historyFileURL = dir.appendingPathComponent("clipboard_history.json")

        self.encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted

        self.decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }

    // MARK: - 保存（带防抖）

    /// 保存历史记录到磁盘（防抖 0.5 秒）
    func saveHistory(_ items: [ClipboardItem]) {
        saveWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            do {
                let data = try self.encoder.encode(items)
                try data.write(to: self.historyFileURL, options: .atomic)
            } catch {
                print("⚠️ 保存历史记录失败: \(error)")
            }
        }
        saveWorkItem = workItem
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.5, execute: workItem)
    }

    /// 立即保存（退出时使用）
    func saveHistoryImmediately(_ items: [ClipboardItem]) {
        saveWorkItem?.cancel()
        do {
            let data = try encoder.encode(items)
            try data.write(to: historyFileURL, options: .atomic)
        } catch {
            print("⚠️ 保存历史记录失败: \(error)")
        }
    }

    // MARK: - 加载

    /// 从磁盘加载历史记录
    func loadHistory() -> [ClipboardItem] {
        guard FileManager.default.fileExists(atPath: historyFileURL.path) else {
            return []
        }
        do {
            let data = try Data(contentsOf: historyFileURL)
            return try decoder.decode([ClipboardItem].self, from: data)
        } catch {
            print("⚠️ 加载历史记录失败: \(error)")
            return []
        }
    }
}
