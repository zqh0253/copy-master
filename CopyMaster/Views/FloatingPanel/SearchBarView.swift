import SwiftUI
import AppKit

/// 可编程聚焦的搜索框（NSViewRepresentable）
struct SearchField: View {
    @Binding var text: String
    @Binding var isActive: Bool
    var onCommit: () -> Void = {}

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11))
                .foregroundColor(
                    isActive ? Color.accentColor : Color(nsColor: .secondaryLabelColor)
                )
            SearchFieldRepresentable(
                text: $text,
                isActive: $isActive,
                onCommit: onCommit
            )
            .frame(width: 120, height: 18)
            if !text.isEmpty {
                Button(action: {
                    text = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundColor(Color(nsColor: .tertiaryLabelColor))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(6)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(
                    isActive ? Color.accentColor : Color(nsColor: .separatorColor),
                    lineWidth: isActive ? 1.5 : 0.5
                )
        )
    }
}

/// NSTextField 包装，支持编程式聚焦/失焦
struct SearchFieldRepresentable: NSViewRepresentable {
    @Binding var text: String
    @Binding var isActive: Bool
    var onCommit: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, isActive: $isActive, onCommit: onCommit)
    }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 12)
        field.placeholderString = "搜索..."
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        // 同步 coordinator 的 bindings
        context.coordinator.text = $text
        context.coordinator.isActive = $isActive
        context.coordinator.onCommit = onCommit

        if nsView.stringValue != text {
            nsView.stringValue = text
        }
        // 编程式聚焦
        if isActive {
            DispatchQueue.main.async {
                if nsView.window?.firstResponder != nsView.currentEditor() {
                    nsView.window?.makeFirstResponder(nsView)
                }
            }
        }
    }

    class Coordinator: NSObject, NSTextFieldDelegate {
        var text: Binding<String>
        var isActive: Binding<Bool>
        var onCommit: () -> Void

        init(text: Binding<String>, isActive: Binding<Bool>, onCommit: @escaping () -> Void) {
            self.text = text
            self.isActive = isActive
            self.onCommit = onCommit
        }

        func controlTextDidChange(_ obj: Notification) {
            if let field = obj.object as? NSTextField {
                text.wrappedValue = field.stringValue
            }
        }

        func controlTextDidEndEditing(_ obj: Notification) {
            isActive.wrappedValue = false
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)) {
                // Enter 键：保留搜索结果，退出搜索焦点
                onCommit()
                return true
            }
            if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
                // Esc 键：清空并退出搜索
                text.wrappedValue = ""
                isActive.wrappedValue = false
                onCommit()
                return true
            }
            return false
        }
    }
}
