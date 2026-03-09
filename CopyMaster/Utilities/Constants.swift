import Foundation

// MARK: - 通知名称常量

extension Notification.Name {
    /// 关闭浮动面板通知
    static let dismissFloatingPanel = Notification.Name("com.copymaster.dismissFloatingPanel")
    /// 快捷键变更通知
    static let hotkeyChanged = Notification.Name("com.copymaster.hotkeyChanged")
}

// MARK: - Date 扩展

extension Date {
    /// 相对时间格式化
    /// 例如: "刚刚"、"3 分钟前"、"2 小时前"、"昨天"、"3月2日"
    var relativeFormatted: String {
        let now = Date()
        let interval = now.timeIntervalSince(self)

        if interval < 60 {
            return "刚刚"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes) 分钟前"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "\(hours) 小时前"
        } else if interval < 172800 {
            return "昨天"
        } else if interval < 604800 {
            let days = Int(interval / 86400)
            return "\(days) 天前"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "M月d日"
            return formatter.string(from: self)
        }
    }
}

// MARK: - UserDefaults 键

enum AppDefaultsKey {
    static let launchAtLogin = "launchAtLogin"
    static let maxHistoryCount = "maxHistoryCount"
    static let playSoundOnCopy = "playSoundOnCopy"
    static let pollingInterval = "pollingInterval"
    static let showSourceApp = "showSourceApp"
    static let hotkeyKeyCode = "hotkeyKeyCode"
    static let hotkeyModifiers = "hotkeyModifiers"
}
