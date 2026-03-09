import AppKit
import Combine

/// 剪贴板监控服务
/// 通过轮询 NSPasteboard.changeCount 检测剪贴板变化
final class ClipboardMonitor: ObservableObject {
    static let shared = ClipboardMonitor()

    @Published var latestItem: ClipboardItem?

    private var timer: Timer?
    private var lastChangeCount: Int = 0
    private let pasteboard = NSPasteboard.general

    /// 轮询间隔（秒）
    var pollingInterval: TimeInterval = 0.5

    /// 标记：是否是自己写入的（避免捕获自己的粘贴操作）
    var isSelfWriting = false

    private init() {}

    // MARK: - 启动/停止

    func startMonitoring() {
        lastChangeCount = pasteboard.changeCount
        timer = Timer.scheduledTimer(withTimeInterval: pollingInterval, repeats: true) { [weak self] _ in
            self?.checkForChanges()
        }
        // 确保 timer 在 common 模式下也能运行
        if let timer = timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - 检测变化

    private func checkForChanges() {
        let currentCount = pasteboard.changeCount
        guard currentCount != lastChangeCount else { return }
        lastChangeCount = currentCount

        // 跳过自己的写入
        guard !isSelfWriting else {
            isSelfWriting = false
            return
        }

        if let item = extractClipboardItem() {
            DispatchQueue.main.async {
                self.latestItem = item
            }
        }
    }

    // MARK: - 提取剪贴板内容

    private func extractClipboardItem() -> ClipboardItem? {
        let sourceApp = NSWorkspace.shared.frontmostApplication
        let bundleID = sourceApp?.bundleIdentifier
        let appName = sourceApp?.localizedName

        // 优先级：图片 > RTF > 纯文本 > 文件URL
        if let imageData = pasteboard.data(forType: .tiff) ?? pasteboard.data(forType: .png),
           let image = NSImage(data: imageData) {
            let fileName = ImageStorageManager.shared.saveImage(image)
            return ClipboardItem(
                type: .image,
                imageFileName: fileName,
                sourceAppBundleID: bundleID,
                sourceAppName: appName
            )
        }

        if let rtfData = pasteboard.data(forType: .rtf),
           let plainText = pasteboard.string(forType: .string) {
            return ClipboardItem(
                type: .richText,
                textContent: plainText,
                rtfData: rtfData,
                sourceAppBundleID: bundleID,
                sourceAppName: appName
            )
        }

        if let text = pasteboard.string(forType: .string), !text.isEmpty {
            return ClipboardItem(
                type: .text,
                textContent: text,
                sourceAppBundleID: bundleID,
                sourceAppName: appName
            )
        }

        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL],
           let firstURL = urls.first {
            return ClipboardItem(
                type: .fileURL,
                fileURL: firstURL.absoluteString,
                sourceAppBundleID: bundleID,
                sourceAppName: appName
            )
        }

        return nil
    }
}
