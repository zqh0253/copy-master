import AppKit

/// 图片文件存储管理器
/// 将剪贴板中的图片保存到磁盘，避免 JSON 膨胀
final class ImageStorageManager {
    static let shared = ImageStorageManager()

    private let imageDirectory: URL

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("CopyMaster/Images", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.imageDirectory = dir
    }

    // MARK: - 保存图片

    /// 保存图片到磁盘，返回文件名
    func saveImage(_ image: NSImage) -> String {
        let fileName = UUID().uuidString + ".png"
        let url = imageDirectory.appendingPathComponent(fileName)

        if let tiff = image.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: url)
        }

        return fileName
    }

    // MARK: - 加载图片

    /// 从磁盘加载图片
    func loadImage(named fileName: String) -> NSImage? {
        let url = imageDirectory.appendingPathComponent(fileName)
        return NSImage(contentsOf: url)
    }

    // MARK: - 删除图片

    /// 删除磁盘上的图片文件
    func deleteImage(named fileName: String) {
        let url = imageDirectory.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: url)
    }

    // MARK: - 生成缩略图

    /// 生成指定大小的缩略图
    func thumbnail(for fileName: String, maxSize: CGFloat = 80) -> NSImage? {
        guard let original = loadImage(named: fileName) else { return nil }

        let originalSize = original.size
        let scale = min(maxSize / originalSize.width, maxSize / originalSize.height, 1.0)
        let newSize = NSSize(
            width: originalSize.width * scale,
            height: originalSize.height * scale
        )

        let thumbnail = NSImage(size: newSize)
        thumbnail.lockFocus()
        original.draw(
            in: NSRect(origin: .zero, size: newSize),
            from: NSRect(origin: .zero, size: originalSize),
            operation: .copy,
            fraction: 1.0
        )
        thumbnail.unlockFocus()

        return thumbnail
    }
}
