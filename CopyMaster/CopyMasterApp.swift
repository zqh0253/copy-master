import SwiftUI

/// CopyMaster 应用入口
@main
struct CopyMasterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // 菜单栏应用，不需要标准窗口
        // 所有窗口通过 AppDelegate 手动管理
        Settings {
            EmptyView()
        }
    }
}
