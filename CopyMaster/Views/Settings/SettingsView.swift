import SwiftUI
import Carbon

/// 设置视图
struct SettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            generalTab
                .tabItem {
                    Label("通用", systemImage: "gear")
                }
                .tag(0)

            hotkeyTab
                .tabItem {
                    Label("快捷键", systemImage: "keyboard")
                }
                .tag(1)

            aboutTab
                .tabItem {
                    Label("关于", systemImage: "info.circle")
                }
                .tag(2)
        }
        .padding(20)
        .frame(width: 420, height: 320)
    }

    // MARK: - 通用设置

    private var generalTab: some View {
        Form {
            Section {
                Toggle("开机自启动", isOn: $viewModel.launchAtLogin)

                Stepper("历史记录上限: \(viewModel.maxHistoryCount) 条",
                        value: $viewModel.maxHistoryCount,
                        in: 50...2000,
                        step: 50)

                Toggle("复制时播放提示音", isOn: $viewModel.playSoundOnCopy)

                Toggle("显示来源应用", isOn: $viewModel.showSourceApp)

                Picker("监控频率", selection: $viewModel.pollingInterval) {
                    Text("高 (0.25秒)").tag(0.25)
                    Text("中 (0.5秒)").tag(0.5)
                    Text("低 (1.0秒)").tag(1.0)
                }
            }
        }
    }

    // MARK: - 快捷键设置

    private var hotkeyTab: some View {
        Form {
            Section {
                HStack {
                    Text("打开剪贴板面板")
                    Spacer()
                    HotkeyRecorderView(viewModel: viewModel)
                }

                Text("点击右侧按钮，然后按下想要的快捷键组合\n需要包含至少一个修饰键（⌘/⌥/⌃/⇧）")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - 关于

    private var aboutTab: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "clipboard")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("CopyMaster")
                .font(.system(size: 20, weight: .bold))

            Text("版本 1.0.0")
                .font(.system(size: 12))
                .foregroundColor(.secondary)

            Text("一款简洁高效的 macOS 剪贴板管理器")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            Text("使用 Swift + SwiftUI 构建")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 快捷键录入控件

struct HotkeyRecorderView: View {
    @ObservedObject var viewModel: SettingsViewModel
    @State private var isRecording = false
    @State private var eventMonitor: Any?

    var body: some View {
        Button(action: {
            if isRecording {
                stopRecording()
            } else {
                startRecording()
            }
        }) {
            Text(isRecording ? "请按下快捷键..." : viewModel.hotkeyDisplayString)
                .font(.system(size: 13, weight: .medium, design: .monospaced))
                .foregroundColor(isRecording ? .accentColor : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(nsColor: .controlBackgroundColor))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(isRecording ? Color.accentColor : Color.gray.opacity(0.3), lineWidth: isRecording ? 2 : 1)
                )
        }
        .buttonStyle(.plain)
        .onDisappear {
            stopRecording()
        }
    }

    private func startRecording() {
        isRecording = true

        // 监听本地键盘事件
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let keyCode = UInt32(event.keyCode)

            // Esc 取消录入
            if keyCode == UInt32(kVK_Escape) {
                self.stopRecording()
                return nil
            }

            // 必须包含至少一个修饰键
            let mods = event.modifierFlags.intersection([.command, .shift, .option, .control])
            guard !mods.isEmpty else {
                return nil
            }

            // 忽略纯修饰键按下
            let pureModifierKeyCodes: Set<UInt32> = [
                UInt32(kVK_Command), UInt32(kVK_Shift), UInt32(kVK_Option), UInt32(kVK_Control),
                UInt32(kVK_RightCommand), UInt32(kVK_RightShift), UInt32(kVK_RightOption), UInt32(kVK_RightControl),
            ]
            guard !pureModifierKeyCodes.contains(keyCode) else {
                return nil
            }

            // 转换为 Carbon modifiers 并更新
            let carbonMods = HotkeyManager.carbonModifiers(from: mods)
            self.viewModel.updateHotkey(keyCode: keyCode, modifiers: carbonMods)
            self.stopRecording()

            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}
