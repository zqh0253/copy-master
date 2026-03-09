# CopyMaster — macOS 剪贴板管理器

## 项目概述
原生 macOS 菜单栏应用（LSUIElement），通过全局快捷键呼出屏幕底部横向滚动面板（类似 Paste），管理剪贴板历史。Swift + SwiftUI + AppKit，零第三方依赖。

## 技术栈
- **语言:** Swift 5.9+, macOS 13+
- **UI:** SwiftUI (视图) + AppKit (NSPanel/NSStatusItem/NSEvent)
- **全局快捷键:** Carbon Events API (`RegisterEventHotKey`)
- **剪贴板监控:** NSPasteboard.changeCount 轮询 (0.5s)
- **持久化:** JSON 文件 + 文件系统图片存储
- **构建:** Swift Package Manager

## 项目结构
```
CopyMaster/
├── CopyMasterApp.swift           # @main 入口, @NSApplicationDelegateAdaptor
├── AppDelegate.swift             # 生命周期: 菜单栏/面板/快捷键/监控 初始化与清理
├── Models/
│   └── ClipboardItem.swift       # 数据模型 (text/richText/image/fileURL), Codable
├── Services/
│   ├── ClipboardMonitor.swift    # 单例, Timer 轮询 NSPasteboard, @Published latestItem
│   ├── HotkeyManager.swift       # 单例, Carbon API 注册全局热键, keyCode↔显示文字转换
│   ├── PersistenceManager.swift  # 单例, JSON 编解码, 防抖写入(0.5s), ~/Library/Application Support/CopyMaster/
│   └── ImageStorageManager.swift # 单例, PNG 文件存储/加载/缩略图, .../CopyMaster/Images/
├── ViewModels/
│   ├── ClipboardHistoryViewModel.swift  # 核心逻辑: 历史管理/去重/过滤/粘贴/收藏
│   └── SettingsViewModel.swift          # UserDefaults 偏好, 快捷键更新
├── Views/
│   ├── FloatingPanel/
│   │   ├── FloatingPanelController.swift # NSPanel 子类, 底部全宽, 记录 previousApp
│   │   ├── FloatingPanelContent.swift    # 主 UI: 顶部工具栏+横向卡片+底部快捷键提示
│   │   ├── ClipboardRowView.swift        # ClipboardCardView (180x190 卡片) + ContentFilter 枚举
│   │   ├── SearchBarView.swift           # 搜索输入框组件
│   │   └── VisualEffectView.swift        # NSVisualEffectView 毛玻璃包装
│   └── Settings/
│       └── SettingsView.swift            # 设置面板(通用/快捷键/关于) + HotkeyRecorderView
└── Utilities/
    └── Constants.swift               # Notification.Name, Date 扩展, UserDefaults key 常量
```

## 核心数据流
```
剪贴板变化
  → ClipboardMonitor (轮询 changeCount, 提取内容, 图片→ImageStorageManager)
  → @Published latestItem
  → ClipboardHistoryViewModel (Combine 订阅, 去重, 插入, 限制数量)
  → @Published items
  → FloatingPanelContent (SwiftUI, 过滤/搜索/渲染卡片)

用户粘贴 (选中卡片 + Enter):
  → ViewModel.pasteItem(): 写入 NSPasteboard
  → 关闭面板 (Notification.dismissFloatingPanel)
  → 激活 previousApp (延迟 50ms)
  → AppleScript 模拟 ⌘V (再延迟 100ms)
```

## 关键设计决策

### 架构模式
- **MVVM:** Model(ClipboardItem) → ViewModel(ClipboardHistoryViewModel) → View(FloatingPanelContent)
- **单例服务:** ClipboardMonitor/HotkeyManager/PersistenceManager/ImageStorageManager
- **通知:** dismissFloatingPanel, hotkeyChanged

### 面板行为
- `NSPanel` + `.nonactivatingPanel` 样式，底部全宽显示
- `canBecomeKey = true` (接收键盘), `canBecomeMain = false`
- `resignKey()` 自动隐藏 (失焦关闭)
- `previousApp` 记录弹出前的前台应用，粘贴后恢复焦点

### 粘贴流程 (时序关键)
1. 写入 NSPasteboard
2. 发送 dismissFloatingPanel 通知 → 面板关闭
3. 延迟 50ms → `previousApp.activate()` 恢复焦点
4. 延迟 100ms → `NSAppleScript("keystroke 'v' using command down")` 模拟粘贴
- **注意:** 需要「自动化」权限 (System Events) 和「辅助功能」权限

### 剪贴板监控
- 0.5s Timer 轮询 `NSPasteboard.general.changeCount`
- 提取优先级: Image(TIFF/PNG) > RTF > Text > FileURL
- `isSelfWriting` 标记防止捕获自己的粘贴操作

### 去重逻辑 (addItem)
1. 顶部相同内容 → 仅更新时间戳
2. 列表中存在相同内容(非置顶) → 删除旧的
3. 超过 maxHistoryCount → 删除最旧的未收藏条目

### 持久化
- JSON: `~/Library/Application Support/CopyMaster/clipboard_history.json`
- 图片: `~/Library/Application Support/CopyMaster/Images/{UUID}.png`
- 防抖写入: DispatchWorkItem 延迟 0.5s
- 退出时同步保存: `saveHistoryImmediately()`

### 全局快捷键
- Carbon API: `RegisterEventHotKey` (不需要辅助功能权限)
- 默认: ⌘+Shift+V, 可在设置中自定义
- HotkeyRecorderView: NSEvent.addLocalMonitorForEvents 录入, 需含修饰键

### 键盘导航 (面板内)
- `← →` 选择卡片, `↩` 粘贴, `⌫` 删除, `P` 收藏, `Esc` 关闭
- 通过 NSViewRepresentable (KeyboardHandlerView) 桥接键盘事件到 SwiftUI

## 构建与运行
```bash
# 开发构建
swift build

# Release 打包为 .app
bash build_app.sh

# 运行
open CopyMaster.app
```

## 权限要求
- **辅助功能** (Accessibility): CGEvent 模拟按键 (AXIsProcessTrustedWithOptions)
- **自动化** (Automation → System Events): AppleScript 模拟 ⌘V

## 线程模型
- **主线程:** UI 更新, AppKit 调用, NSEvent 监听
- **RunLoop.common:** ClipboardMonitor Timer
- **DispatchQueue.global(.utility):** 防抖持久化写入
- **DispatchQueue.main.asyncAfter:** 粘贴时序控制 (焦点恢复 + 模拟按键)
