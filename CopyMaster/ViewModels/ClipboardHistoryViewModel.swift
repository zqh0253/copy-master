import Foundation
import Combine
import AppKit

/// 剪贴板历史 ViewModel
/// 管理历史记录列表、搜索、过滤、粘贴、收藏等核心逻辑
final class ClipboardHistoryViewModel: ObservableObject {
    @Published var items: [ClipboardItem] = []

    private let monitor = ClipboardMonitor.shared
    private let persistence = PersistenceManager.shared
    private var cancellables = Set<AnyCancellable>()
    private var maxHistoryCount: Int

    init(maxHistoryCount: Int = 500) {
        self.maxHistoryCount = maxHistoryCount

        // 从磁盘加载历史记录
        items = persistence.loadHistory()

        // 订阅剪贴板变化
        monitor.$latestItem
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newItem in
                self?.addItem(newItem)
            }
            .store(in: &cancellables)
    }

    // MARK: - 过滤和搜索

    /// 根据搜索词和过滤类型返回过滤后的列表
    func filteredItems(search: String, filter: ContentFilter) -> [ClipboardItem] {
        var result = items

        // 按类型/收藏过滤
        switch filter {
        case .all:
            break
        case .text:
            result = result.filter { $0.type == .text || $0.type == .richText }
        case .images:
            result = result.filter { $0.type == .image }
        case .favorites:
            result = result.filter { $0.isPinned }
        }

        // 按搜索词过滤
        if !search.isEmpty {
            result = result.filter { item in
                item.textContent?.localizedCaseInsensitiveContains(search) == true ||
                item.sourceAppName?.localizedCaseInsensitiveContains(search) == true ||
                item.fileURL?.localizedCaseInsensitiveContains(search) == true
            }
        }

        return result
    }

    // MARK: - 添加条目

    /// 添加新的剪贴板条目
    func addItem(_ item: ClipboardItem) {
        // 去重：如果最新的条目内容完全相同，只更新时间戳
        if let firstIndex = items.firstIndex(where: { existingItem in
            switch (existingItem.type, item.type) {
            case (.text, .text), (.richText, .richText):
                return existingItem.textContent == item.textContent
            case (.image, .image):
                return existingItem.imageFileName == item.imageFileName
            case (.fileURL, .fileURL):
                return existingItem.fileURL == item.fileURL
            default:
                return false
            }
        }), firstIndex == 0 {
            // 相同内容在顶部，更新时间戳
            items[0] = ClipboardItem(
                id: items[0].id,
                type: items[0].type,
                dateCreated: Date(),
                textContent: items[0].textContent,
                rtfData: items[0].rtfData,
                imageFileName: items[0].imageFileName,
                fileURL: items[0].fileURL,
                sourceAppBundleID: item.sourceAppBundleID,
                sourceAppName: item.sourceAppName,
                isPinned: items[0].isPinned,
                pasteCount: items[0].pasteCount
            )
            persistence.saveHistory(items)
            return
        }

        // 插入新条目到顶部
        items.insert(item, at: 0)

        // 如果相同内容在列表中已存在（但不在顶部），移除旧的
        for i in stride(from: items.count - 1, through: 1, by: -1) {
            let existing = items[i]
            if existing.type == item.type {
                let isDuplicate: Bool
                switch item.type {
                case .text, .richText:
                    isDuplicate = existing.textContent == item.textContent
                case .image:
                    isDuplicate = existing.imageFileName == item.imageFileName
                case .fileURL:
                    isDuplicate = existing.fileURL == item.fileURL
                }
                if isDuplicate && !existing.isPinned {
                    items.remove(at: i)
                }
            }
        }

        // 强制执行历史上限（但不删除收藏的条目）
        while items.count > maxHistoryCount {
            if let lastUnpinnedIndex = items.lastIndex(where: { !$0.isPinned }) {
                // 如果是图片，清理磁盘文件
                let removedItem = items[lastUnpinnedIndex]
                if removedItem.type == .image, let fileName = removedItem.imageFileName {
                    ImageStorageManager.shared.deleteImage(named: fileName)
                }
                items.remove(at: lastUnpinnedIndex)
            } else {
                break
            }
        }

        persistence.saveHistory(items)
    }

    // MARK: - 粘贴

    /// 将选中的条目粘贴到前台应用
    func pasteItem(_ item: ClipboardItem) {
        // 1. 标记自写入
        monitor.isSelfWriting = true

        // 2. 写入系统剪贴板
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        switch item.type {
        case .text:
            pasteboard.setString(item.textContent ?? "", forType: .string)

        case .richText:
            if let rtfData = item.rtfData {
                pasteboard.setData(rtfData, forType: .rtf)
            }
            if let text = item.textContent {
                pasteboard.setString(text, forType: .string)
            }

        case .image:
            if let fileName = item.imageFileName,
               let image = ImageStorageManager.shared.loadImage(named: fileName) {
                pasteboard.writeObjects([image])
            }

        case .fileURL:
            if let urlString = item.fileURL, let url = URL(string: urlString) {
                pasteboard.writeObjects([url as NSURL])
            }
        }

        // 3. 更新粘贴计数
        if let idx = items.firstIndex(where: { $0.id == item.id }) {
            items[idx].pasteCount += 1
            persistence.saveHistory(items)
        }

        // 4. 先关闭面板，恢复焦点到之前的应用，再模拟粘贴
        let previousApp = (NSApp.windows.compactMap { $0 as? FloatingPanelController }.first)?.previousApp

        // 关闭面板
        NotificationCenter.default.post(name: .dismissFloatingPanel, object: nil)

        // 激活之前的应用，确认焦点回去后再模拟 ⌘V
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            if let app = previousApp {
                app.activate(options: [.activateIgnoringOtherApps])
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                // 双重保险：再次确保目标应用在前台
                if let app = previousApp, !app.isActive {
                    app.activate(options: [.activateIgnoringOtherApps])
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self?.simulatePaste()
                }
            }
        }
    }

    // MARK: - 收藏

    /// 切换收藏状态
    func togglePin(_ item: ClipboardItem) {
        if let idx = items.firstIndex(where: { $0.id == item.id }) {
            items[idx].isPinned.toggle()
            persistence.saveHistory(items)
        }
    }

    // MARK: - 删除

    /// 删除单条记录
    func deleteItem(_ item: ClipboardItem) {
        items.removeAll { $0.id == item.id }
        if item.type == .image, let fileName = item.imageFileName {
            ImageStorageManager.shared.deleteImage(named: fileName)
        }
        persistence.saveHistory(items)
    }

    /// 清空所有未收藏的记录
    func clearAll() {
        // 删除未收藏图片的磁盘文件
        for item in items where !item.isPinned && item.type == .image {
            if let fileName = item.imageFileName {
                ImageStorageManager.shared.deleteImage(named: fileName)
            }
        }
        items = items.filter { $0.isPinned }
        persistence.saveHistory(items)
    }

    // MARK: - 退出时保存

    /// 立即保存（应用退出时调用）
    func saveBeforeQuit() {
        persistence.saveHistoryImmediately(items)
    }

    // MARK: - 模拟粘贴

    /// 使用 CGEvent 模拟 ⌘+V 按键
    private func simulatePaste() {
        let frontApp = NSWorkspace.shared.frontmostApplication
        print("📋 模拟粘贴 → 当前前台应用: \(frontApp?.localizedName ?? "nil")")

        // 获取目标应用的 PID，将事件直接发送给它
        let pid = frontApp?.processIdentifier ?? 0

        let source = CGEventSource(stateID: .hidSystemState)
        source?.localEventsSuppressionInterval = 0.0

        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false) else {
            print("⚠️ 无法创建 CGEvent")
            return
        }

        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand

        // 直接发送到目标进程
        keyDown.postToPid(pid)
        keyUp.postToPid(pid)

        print("✅ 模拟粘贴已发送 (PID: \(pid))")
    }

    // MARK: - 更新设置

    func updateMaxHistoryCount(_ count: Int) {
        maxHistoryCount = count
    }
}
