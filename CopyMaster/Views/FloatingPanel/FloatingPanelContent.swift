import SwiftUI
import Carbon

/// 底部横向滚动面板主视图（Paste 风格配色）
struct FloatingPanelContent: View {
    @ObservedObject var viewModel: ClipboardHistoryViewModel
    @State private var selectedIndex: Int = 0
    @State private var selectedFilter: ContentFilter = .all
    @State private var searchText = ""
    @State private var isSearchFocused = false

    // 主背景色
    private let bgColor = Color(nsColor: .windowBackgroundColor)

    /// 计算属性：根据搜索词和过滤条件返回过滤后的列表
    private var filteredItems: [ClipboardItem] {
        viewModel.filteredItems(search: searchText, filter: selectedFilter)
    }

    var body: some View {
        VStack(spacing: 0) {
            // --- 顶部工具栏 ---
            topBar
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)

            Divider()

            // --- 横向卡片列表 ---
            if filteredItems.isEmpty {
                emptyStateView
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 12) {
                            ForEach(Array(filteredItems.enumerated()), id: \.element.id) { index, item in
                                ClipboardCardView(
                                    item: item,
                                    isSelected: index == selectedIndex,
                                    index: index,
                                    onPaste: { viewModel.pasteItem(item) },
                                    onTogglePin: { viewModel.togglePin(item) },
                                    onDelete: {
                                        viewModel.deleteItem(item)
                                        let newCount = filteredItems.count
                                        if selectedIndex >= newCount {
                                            selectedIndex = max(0, newCount - 1)
                                        }
                                    }
                                )
                                .id(item.id)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                    }
                    .id("\(selectedFilter.rawValue)-\(searchText)")
                    .onChange(of: selectedIndex) { newIndex in
                        withAnimation(.easeInOut(duration: 0.25)) {
                            proxy.scrollTo(filteredItems.indices.contains(newIndex) ? filteredItems[newIndex].id : nil, anchor: .center)
                        }
                    }
                }
            }

            Divider()

            // --- 底部快捷键提示 ---
            bottomHintBar
                .padding(.horizontal, 20)
                .padding(.bottom, 10)
                .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(bgColor)
        .onAppear {
            selectedIndex = 0
        }
        .onChange(of: searchText) { _ in
            selectedIndex = 0
        }
        .onChange(of: selectedFilter) { _ in
            selectedIndex = 0
        }
        .background(
            KeyboardHandler(
                onLeft: { navigateLeft() },
                onRight: { navigateRight() },
                onEnter: { pasteSelected() },
                onEscape: { handleEscape() },
                onDelete: { deleteSelected() },
                onPin: { pinSelected() },
                onSearch: { activateSearch() },
                onFilterImages: { switchFilter(.images) },
                onFilterFavorites: { switchFilter(.favorites) }
            )
        )
    }

    // MARK: - 导航

    private func navigateLeft() {
        let count = filteredItems.count
        guard count > 0 else { return }
        withAnimation {
            selectedIndex = max(0, selectedIndex - 1)
        }
    }

    private func navigateRight() {
        let count = filteredItems.count
        guard count > 0 else { return }
        withAnimation {
            selectedIndex = min(count - 1, selectedIndex + 1)
        }
    }

    private func pasteSelected() {
        guard selectedIndex < filteredItems.count else { return }
        viewModel.pasteItem(filteredItems[selectedIndex])
    }

    private func deleteSelected() {
        guard selectedIndex < filteredItems.count else { return }
        viewModel.deleteItem(filteredItems[selectedIndex])
        let newCount = filteredItems.count
        if selectedIndex >= newCount {
            selectedIndex = max(0, newCount - 1)
        }
    }

    private func pinSelected() {
        guard selectedIndex < filteredItems.count else { return }
        viewModel.togglePin(filteredItems[selectedIndex])
    }

    private func dismiss() {
        NotificationCenter.default.post(name: .dismissFloatingPanel, object: nil)
    }

    private func handleEscape() {
        if isSearchFocused {
            isSearchFocused = false
            searchText = ""
            DispatchQueue.main.async {
                restoreKeyboardFocus()
            }
        } else if selectedFilter != .all {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedFilter = .all
                selectedIndex = 0
            }
        } else {
            dismiss()
        }
    }

    private func activateSearch() {
        isSearchFocused = true
    }

    private func switchFilter(_ filter: ContentFilter) {
        withAnimation(.easeInOut(duration: 0.2)) {
            if selectedFilter == filter {
                selectedFilter = .all
            } else {
                selectedFilter = filter
            }
            selectedIndex = 0
        }
    }

    private func restoreKeyboardFocus() {
        guard let window = NSApp.keyWindow else { return }
        func findKeyboardHandler(in view: NSView) -> KeyboardHandlerView? {
            if let handler = view as? KeyboardHandlerView { return handler }
            for subview in view.subviews {
                if let found = findKeyboardHandler(in: subview) { return found }
            }
            return nil
        }
        if let contentView = window.contentView,
           let handler = findKeyboardHandler(in: contentView) {
            window.makeFirstResponder(handler)
        }
    }

    // MARK: - 子视图

    private var topBar: some View {
        HStack(spacing: 12) {
            // 标题
            HStack(spacing: 6) {
                Image(systemName: "clipboard")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(nsColor: .labelColor))
                Text("CopyMaster")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(nsColor: .labelColor))
            }

            // 过滤标签
            HStack(spacing: 4) {
                ForEach(ContentFilter.allCases, id: \.self) { filter in
                    filterButton(filter)
                }
            }

            Spacer()

            // 搜索框
            SearchField(text: $searchText, isActive: $isSearchFocused, onCommit: {
                // 搜索完成，退出搜索模式
                isSearchFocused = false
                DispatchQueue.main.async {
                    restoreKeyboardFocus()
                }
            })

            // 记录数
            Text("\(viewModel.items.count) 条")
                .font(.system(size: 11))
                .foregroundColor(Color(nsColor: .tertiaryLabelColor))

            // 清空按钮
            Button(action: { viewModel.clearAll() }) {
                Image(systemName: "trash")
                    .font(.system(size: 11))
                    .foregroundColor(.red.opacity(0.7))
            }
            .buttonStyle(.plain)
            .help("清空未收藏记录")
        }
    }

    private func filterButton(_ filter: ContentFilter) -> some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedFilter = filter
                selectedIndex = 0
            }
        }) {
            HStack(spacing: 3) {
                Image(systemName: filter.icon)
                    .font(.system(size: 9))
                Text(filter.rawValue)
                    .font(.system(size: 11, weight: selectedFilter == filter ? .semibold : .regular))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                selectedFilter == filter
                    ? Color.accentColor
                    : Color(nsColor: .controlBackgroundColor)
            )
            .foregroundColor(
                selectedFilter == filter
                    ? .white
                    : Color(nsColor: .secondaryLabelColor)
            )
            .cornerRadius(5)
            .overlay(
                RoundedRectangle(cornerRadius: 5)
                    .stroke(
                        selectedFilter == filter ? Color.clear : Color(nsColor: .separatorColor).opacity(0.3),
                        lineWidth: 0.5
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var emptyStateView: some View {
        HStack {
            Spacer()
            VStack(spacing: 8) {
                Image(systemName: searchText.isEmpty ? "clipboard" : "magnifyingglass")
                    .font(.system(size: 28))
                    .foregroundColor(Color(nsColor: .tertiaryLabelColor))
                Text(searchText.isEmpty ? "暂无剪贴板记录" : "未找到匹配内容")
                    .font(.system(size: 13))
                    .foregroundColor(Color(nsColor: .secondaryLabelColor))
            }
            Spacer()
        }
        .frame(maxHeight: .infinity)
    }

    private var bottomHintBar: some View {
        HStack(spacing: 16) {
            keyHint(keys: "← →", action: "选择")
            keyHint(keys: "↩", action: "粘贴")
            keyHint(keys: "⌫", action: "删除")
            keyHint(keys: "P", action: "收藏")
            keyHint(keys: "F", action: "搜索")
            keyHint(keys: "I", action: "图片")
            keyHint(keys: "S", action: "收藏夹")
            keyHint(keys: "Esc", action: "返回/关闭")
            Spacer()
        }
    }

    private func keyHint(keys: String, action: String) -> some View {
        HStack(spacing: 4) {
            Text(keys)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(Color(nsColor: .secondaryLabelColor))
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(3)
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(Color(nsColor: .separatorColor).opacity(0.5), lineWidth: 0.5)
                )
            Text(action)
                .font(.system(size: 10))
                .foregroundColor(Color(nsColor: .tertiaryLabelColor))
        }
    }
}

// MARK: - 键盘事件处理

/// 用 NSViewRepresentable 捕获键盘事件
struct KeyboardHandler: NSViewRepresentable {
    var onLeft: () -> Void
    var onRight: () -> Void
    var onEnter: () -> Void
    var onEscape: () -> Void
    var onDelete: () -> Void
    var onPin: () -> Void
    var onSearch: () -> Void
    var onFilterImages: () -> Void
    var onFilterFavorites: () -> Void

    func makeNSView(context: Context) -> KeyboardHandlerView {
        let view = KeyboardHandlerView()
        view.onLeft = onLeft
        view.onRight = onRight
        view.onEnter = onEnter
        view.onEscape = onEscape
        view.onDelete = onDelete
        view.onPin = onPin
        view.onSearch = onSearch
        view.onFilterImages = onFilterImages
        view.onFilterFavorites = onFilterFavorites
        DispatchQueue.main.async {
            view.window?.makeFirstResponder(view)
        }
        return view
    }

    func updateNSView(_ nsView: KeyboardHandlerView, context: Context) {
        nsView.onLeft = onLeft
        nsView.onRight = onRight
        nsView.onEnter = onEnter
        nsView.onEscape = onEscape
        nsView.onDelete = onDelete
        nsView.onPin = onPin
        nsView.onSearch = onSearch
        nsView.onFilterImages = onFilterImages
        nsView.onFilterFavorites = onFilterFavorites
    }
}

class KeyboardHandlerView: NSView {
    var onLeft: (() -> Void)?
    var onRight: (() -> Void)?
    var onEnter: (() -> Void)?
    var onEscape: (() -> Void)?
    var onDelete: (() -> Void)?
    var onPin: (() -> Void)?
    var onSearch: (() -> Void)?
    var onFilterImages: (() -> Void)?
    var onFilterFavorites: (() -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        switch Int(event.keyCode) {
        case kVK_LeftArrow:
            onLeft?()
        case kVK_RightArrow:
            onRight?()
        case kVK_Return:
            onEnter?()
        case kVK_Escape:
            onEscape?()
        case kVK_Delete:
            onDelete?()
        case kVK_ANSI_P:
            onPin?()
        case kVK_ANSI_F:
            onSearch?()
        case kVK_ANSI_I:
            onFilterImages?()
        case kVK_ANSI_S:
            onFilterFavorites?()
        default:
            super.keyDown(with: event)
        }
    }
}
