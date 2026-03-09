import Foundation
import AppKit

// MARK: - Clipboard Item Type

/// 剪贴板内容类型
enum ClipboardItemType: String, Codable, CaseIterable {
    case text       // 纯文本
    case richText   // 富文本 (RTF)
    case image      // 图片
    case fileURL    // 文件路径
}

// MARK: - Clipboard Item

/// 单条剪贴板历史记录
struct ClipboardItem: Identifiable, Codable, Hashable {
    let id: UUID
    let type: ClipboardItemType
    let dateCreated: Date

    // --- 内容字段（每种类型只填充一个） ---
    var textContent: String?
    var rtfData: Data?
    var imageFileName: String?
    var fileURL: String?

    // --- 元数据 ---
    var sourceAppBundleID: String?
    var sourceAppName: String?
    var isPinned: Bool
    var pasteCount: Int

    // MARK: - 初始化

    init(
        id: UUID = UUID(),
        type: ClipboardItemType,
        dateCreated: Date = Date(),
        textContent: String? = nil,
        rtfData: Data? = nil,
        imageFileName: String? = nil,
        fileURL: String? = nil,
        sourceAppBundleID: String? = nil,
        sourceAppName: String? = nil,
        isPinned: Bool = false,
        pasteCount: Int = 0
    ) {
        self.id = id
        self.type = type
        self.dateCreated = dateCreated
        self.textContent = textContent
        self.rtfData = rtfData
        self.imageFileName = imageFileName
        self.fileURL = fileURL
        self.sourceAppBundleID = sourceAppBundleID
        self.sourceAppName = sourceAppName
        self.isPinned = isPinned
        self.pasteCount = pasteCount
    }

    // MARK: - 计算属性

    /// 预览文本（截断显示）
    var previewText: String {
        switch type {
        case .text, .richText:
            let raw = textContent ?? ""
            if raw.count > 200 {
                return String(raw.prefix(200)) + "..."
            }
            return raw
        case .image:
            return "📷 图片"
        case .fileURL:
            if let path = fileURL, let url = URL(string: path) {
                return "📁 " + url.lastPathComponent
            }
            return "📁 文件"
        }
    }

    /// 内容哈希，用于去重判断
    var contentHash: Int {
        var hasher = Hasher()
        hasher.combine(type)
        hasher.combine(textContent)
        hasher.combine(imageFileName)
        hasher.combine(fileURL)
        return hasher.finalize()
    }

    // MARK: - Hashable

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: ClipboardItem, rhs: ClipboardItem) -> Bool {
        lhs.id == rhs.id
    }
}
