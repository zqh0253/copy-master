import AppKit
import SwiftUI
import Carbon

/// AppDelegate
/// 管理菜单栏图标、浮动面板、快捷键和剪贴板监控的生命周期
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var floatingPanel: FloatingPanelController!
    private let viewModel = ClipboardHistoryViewModel()
    private var settingsWindow: NSWindow?

    // MARK: - 应用生命周期

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 1. 请求辅助功能权限（模拟粘贴需要）
        requestAccessibilityIfNeeded()

        // 2. 设置菜单栏图标
        setupMenuBar()

        // 3. 创建浮动面板（创建一次，显示/隐藏切换）
        let content = FloatingPanelContent(viewModel: viewModel)
        floatingPanel = FloatingPanelController(contentView: content)

        // 4. 注册全局快捷键（从 UserDefaults 读取保存的快捷键）
        HotkeyManager.shared.onHotkeyPressed = { [weak self] in
            self?.toggleFloatingPanel()
        }
        let defaults = UserDefaults.standard
        let keyCode = defaults.object(forKey: AppDefaultsKey.hotkeyKeyCode) as? UInt32 ?? UInt32(kVK_ANSI_V)
        let modifiers = defaults.object(forKey: AppDefaultsKey.hotkeyModifiers) as? UInt32 ?? UInt32(cmdKey | shiftKey)
        HotkeyManager.shared.register(keyCode: keyCode, modifiers: modifiers)

        // 5. 启动剪贴板监控
        ClipboardMonitor.shared.startMonitoring()

        // 6. 监听关闭面板通知
        NotificationCenter.default.addObserver(
            forName: .dismissFloatingPanel,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            let previousApp = self.floatingPanel.previousApp
            self.floatingPanel.orderOut(nil)
            previousApp?.activate(options: [.activateIgnoringOtherApps])
        }

        print("✅ CopyMaster 已启动")
    }

    func applicationWillTerminate(_ notification: Notification) {
        // 清理资源
        ClipboardMonitor.shared.stopMonitoring()
        HotkeyManager.shared.unregister()
        viewModel.saveBeforeQuit()
        print("👋 CopyMaster 已退出")
    }

    // MARK: - 菜单栏

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            // 使用 SF Symbol 作为菜单栏图标
            if let image = NSImage(systemSymbolName: "clipboard", accessibilityDescription: "CopyMaster") {
                image.isTemplate = true  // 自动适配亮/暗菜单栏
                button.image = image
            } else {
                button.title = "📋"
            }
        }

        let menu = NSMenu()

        let showItem = NSMenuItem(title: "显示剪贴板历史", action: #selector(showPanel), keyEquivalent: "")
        showItem.target = self
        menu.addItem(showItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "偏好设置...", action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let clearItem = NSMenuItem(title: "清空历史", action: #selector(clearHistory), keyEquivalent: "")
        clearItem.target = self
        menu.addItem(clearItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出 CopyMaster", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    // MARK: - 面板切换

    private func toggleFloatingPanel() {
        if floatingPanel.isVisible {
            let previousApp = floatingPanel.previousApp
            floatingPanel.orderOut(nil)
            previousApp?.activate(options: [.activateIgnoringOtherApps])
        } else {
            floatingPanel.showAtBottom()
        }
    }

    // MARK: - 菜单操作

    @objc private func showPanel() {
        floatingPanel.showAtBottom()
    }

    @objc private func showSettings() {
        if let existingWindow = settingsWindow, existingWindow.isVisible {
            existingWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView(viewModel: SettingsViewModel())
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 320),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.contentView = NSHostingView(rootView: settingsView)
        window.title = "CopyMaster 偏好设置"
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.isReleasedWhenClosed = false
        NSApp.activate(ignoringOtherApps: true)

        settingsWindow = window
    }

    @objc private func clearHistory() {
        let alert = NSAlert()
        alert.messageText = "确认清空历史记录？"
        alert.informativeText = "已收藏的条目不会被删除。此操作不可撤销。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "清空")
        alert.addButton(withTitle: "取消")

        if alert.runModal() == .alertFirstButtonReturn {
            viewModel.clearAll()
        }
    }

    @objc private func quitApp() {
        ClipboardMonitor.shared.stopMonitoring()
        HotkeyManager.shared.unregister()
        viewModel.saveBeforeQuit()
        NSApp.terminate(nil)
    }

    // MARK: - 辅助功能权限

    private func requestAccessibilityIfNeeded() {
        // 延迟检查，给系统时间注册进程
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            // 静默检查，不让系统自动弹提示
            let trusted = AXIsProcessTrusted()
            if trusted {
                print("✅ 辅助功能权限已授予")
            } else {
                print("⚠️ 辅助功能权限未授予")
                let alert = NSAlert()
                alert.messageText = "需要辅助功能权限"
                alert.informativeText = "CopyMaster 需要「辅助功能」权限才能自动粘贴。\n\n请前往：系统设置 → 隐私与安全性 → 辅助功能\n\n找到 CopyMaster 并开启开关。授权后请重启应用。"
                alert.alertStyle = .warning
                alert.addButton(withTitle: "打开系统设置")
                alert.addButton(withTitle: "稍后")

                if alert.runModal() == .alertFirstButtonReturn {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                }
            }
        }
    }
}
