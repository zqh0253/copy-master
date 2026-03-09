import Foundation
import Carbon

/// 设置 ViewModel
/// 使用 UserDefaults 存储用户偏好
final class SettingsViewModel: ObservableObject {
    @Published var launchAtLogin: Bool {
        didSet { UserDefaults.standard.set(launchAtLogin, forKey: AppDefaultsKey.launchAtLogin) }
    }

    @Published var maxHistoryCount: Int {
        didSet { UserDefaults.standard.set(maxHistoryCount, forKey: AppDefaultsKey.maxHistoryCount) }
    }

    @Published var playSoundOnCopy: Bool {
        didSet { UserDefaults.standard.set(playSoundOnCopy, forKey: AppDefaultsKey.playSoundOnCopy) }
    }

    @Published var pollingInterval: Double {
        didSet {
            UserDefaults.standard.set(pollingInterval, forKey: AppDefaultsKey.pollingInterval)
            ClipboardMonitor.shared.pollingInterval = pollingInterval
        }
    }

    @Published var showSourceApp: Bool {
        didSet { UserDefaults.standard.set(showSourceApp, forKey: AppDefaultsKey.showSourceApp) }
    }

    // MARK: - 快捷键

    @Published var hotkeyKeyCode: UInt32
    @Published var hotkeyModifiers: UInt32

    /// 当前快捷键的显示文本
    var hotkeyDisplayString: String {
        HotkeyManager.displayString(keyCode: hotkeyKeyCode, modifiers: hotkeyModifiers)
    }

    init() {
        let defaults = UserDefaults.standard
        self.launchAtLogin = defaults.bool(forKey: AppDefaultsKey.launchAtLogin)
        self.maxHistoryCount = defaults.object(forKey: AppDefaultsKey.maxHistoryCount) as? Int ?? 500
        self.playSoundOnCopy = defaults.bool(forKey: AppDefaultsKey.playSoundOnCopy)
        self.pollingInterval = defaults.object(forKey: AppDefaultsKey.pollingInterval) as? Double ?? 0.5
        self.showSourceApp = defaults.object(forKey: AppDefaultsKey.showSourceApp) as? Bool ?? true

        // 快捷键：默认 ⌘+Shift+V
        if let saved = defaults.object(forKey: AppDefaultsKey.hotkeyKeyCode) as? UInt32 {
            self.hotkeyKeyCode = saved
        } else {
            self.hotkeyKeyCode = UInt32(kVK_ANSI_V)
        }
        if let saved = defaults.object(forKey: AppDefaultsKey.hotkeyModifiers) as? UInt32 {
            self.hotkeyModifiers = saved
        } else {
            self.hotkeyModifiers = UInt32(cmdKey | shiftKey)
        }
    }

    /// 更新快捷键
    func updateHotkey(keyCode: UInt32, modifiers: UInt32) {
        hotkeyKeyCode = keyCode
        hotkeyModifiers = modifiers

        // 保存到 UserDefaults
        UserDefaults.standard.set(keyCode, forKey: AppDefaultsKey.hotkeyKeyCode)
        UserDefaults.standard.set(modifiers, forKey: AppDefaultsKey.hotkeyModifiers)

        // 立即重新注册
        HotkeyManager.shared.register(keyCode: keyCode, modifiers: modifiers)

        // 发送通知
        NotificationCenter.default.post(name: .hotkeyChanged, object: nil)
    }
}
