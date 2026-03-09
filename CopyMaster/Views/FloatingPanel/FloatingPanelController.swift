import AppKit
import SwiftUI

/// 底部面板控制器
/// 横跨屏幕底部的半透明面板，类似 Paste 风格
final class FloatingPanelController: NSPanel {

    /// 面板弹出前的前台应用（用于粘贴后恢复焦点）
    var previousApp: NSRunningApplication?

    init<Content: View>(contentView: Content) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 260),
            styleMask: [.nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        // --- 面板行为 ---
        self.isFloatingPanel = true
        self.level = .floating
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.titleVisibility = .hidden
        self.titlebarAppearsTransparent = true
        self.isMovableByWindowBackground = false
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true

        // 允许接收键盘事件（左右键导航）
        self.becomesKeyOnlyIfNeeded = false

        // 嵌入 SwiftUI 视图
        self.contentView = NSHostingView(rootView: contentView)
    }

    // 允许成为 key window（接收键盘输入）
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    // 失去焦点时自动隐藏并恢复前台应用
    override func resignKey() {
        super.resignKey()
        let appToRestore = previousApp
        self.orderOut(nil)
        appToRestore?.activate(options: [.activateIgnoringOtherApps])
    }

    /// 在屏幕底部全宽显示面板
    func showAtBottom() {
        // 记录当前前台应用（面板弹出前）
        previousApp = NSWorkspace.shared.frontmostApplication

        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: {
            NSMouseInRect(mouseLocation, $0.frame, false)
        }) ?? NSScreen.main

        guard let screen = screen else { return }

        let screenFrame = screen.frame
        let panelHeight: CGFloat = 260
        // 全宽铺在屏幕底部
        let panelFrame = NSRect(
            x: screenFrame.origin.x,
            y: screenFrame.origin.y,
            width: screenFrame.width,
            height: panelHeight
        )
        self.setFrame(panelFrame, display: true)

        self.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
