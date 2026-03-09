import SwiftUI

/// 内容过滤类型
enum ContentFilter: String, CaseIterable {
    case all = "全部"
    case text = "文本"
    case images = "图片"
    case favorites = "收藏"

    var icon: String {
        switch self {
        case .all: return "tray.full"
        case .text: return "doc.text"
        case .images: return "photo"
        case .favorites: return "star.fill"
        }
    }
}

/// 剪贴板卡片视图（横向卡片样式，Paste 风格）
struct ClipboardCardView: View {
    let item: ClipboardItem
    let isSelected: Bool
    let index: Int
    let onPaste: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // --- 顶部彩色标签栏 ---
            HStack(spacing: 4) {
                typeLabel
                Spacer()
                if item.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 8))
                        .foregroundColor(.white)
                }
                Text("\(index + 1)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(.horizontal, 10)
            .padding(.top, 7)
            .padding(.bottom, 5)
            .background(typeBannerColor)

            // --- 内容区 ---
            VStack(alignment: .leading, spacing: 6) {
                if item.type == .image {
                    if let fileName = item.imageFileName,
                       let thumbnail = ImageStorageManager.shared.thumbnail(for: fileName, maxSize: 120) {
                        Image(nsImage: thumbnail)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxHeight: 100)
                            .cornerRadius(4)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                } else {
                    Text(item.previewText)
                        .font(.system(size: 12))
                        .foregroundColor(Color(nsColor: .labelColor))
                        .lineLimit(5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Spacer(minLength: 0)

                // --- 底部信息 ---
                HStack(spacing: 4) {
                    if let appName = item.sourceAppName {
                        Text(appName)
                            .font(.system(size: 9))
                            .foregroundColor(Color(nsColor: .tertiaryLabelColor))
                    }
                    Spacer()
                    Text(item.dateCreated.relativeFormatted)
                        .font(.system(size: 9))
                        .foregroundColor(Color(nsColor: .tertiaryLabelColor))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .frame(width: 180, height: 190)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(
                    isSelected ? typeBannerColor : Color(nsColor: .separatorColor).opacity(0.3),
                    lineWidth: isSelected ? 2.5 : 0.5
                )
        )
        .scaleEffect(isSelected ? 1.03 : 1.0)
        .shadow(color: isSelected ? typeBannerColor.opacity(0.4) : Color.black.opacity(0.1), radius: isSelected ? 10 : 3, y: isSelected ? 2 : 1)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
        .onTapGesture(perform: onPaste)
        .contentShape(Rectangle())
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }

    // MARK: - 子视图

    private var typeLabel: some View {
        HStack(spacing: 3) {
            Image(systemName: typeIconName)
                .font(.system(size: 9, weight: .bold))
            Text(typeLabelText)
                .font(.system(size: 9, weight: .bold))
        }
        .foregroundColor(.white)
    }

    private var typeIconName: String {
        switch item.type {
        case .text: return "doc.text"
        case .richText: return "doc.richtext"
        case .image: return "photo"
        case .fileURL: return "folder"
        }
    }

    private var typeLabelText: String {
        switch item.type {
        case .text: return "文本"
        case .richText: return "富文本"
        case .image: return "图片"
        case .fileURL: return "文件"
        }
    }

    private var typeBannerColor: Color {
        switch item.type {
        case .text: return Color(red: 0.20, green: 0.60, blue: 0.86)     // 蓝色
        case .richText: return Color(red: 0.58, green: 0.39, blue: 0.87) // 紫色
        case .image: return Color(red: 0.30, green: 0.78, blue: 0.47)    // 绿色
        case .fileURL: return Color(red: 0.93, green: 0.62, blue: 0.21)  // 橙色
        }
    }
}
