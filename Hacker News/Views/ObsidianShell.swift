import SwiftUI

// MARK: - Shell

struct ObsidianShell: View {
    @Bindable var viewModel: FeedViewModel
    var authManager: HNAuthManager
    var hideManager: HNHideManager
    var controller: StyleController

    @State private var open = true
    @State private var showingLogin = false

    private let railW: CGFloat = 52
    private let sidebarW: CGFloat = 340
    private let gap: CGFloat = 10

    private var detailIsOpaque: Bool {
        viewModel.selectedStory != nil || viewModel.viewingUserProfileURL != nil || viewModel.showingSettings
    }

    private func setOpen(_ value: Bool) {
        withAnimation(value ? Obsidian.open : Obsidian.close) { open = value }
    }

    var body: some View {
        ZStack {
            DitherBackdrop { calmMask }

            HStack(spacing: 0) {
                rail
                    .frame(width: railW)

                ObsidianSidebar(viewModel: viewModel, authManager: authManager, open: open)
                    .frame(width: sidebarW)
                    .frame(width: open ? sidebarW : 0, alignment: .leading)
                    .clipped()

                detail
                    .padding(.trailing, gap)
                    .padding(.bottom, gap)
            }
        }
        .environment(\.appStyle, .obsidian)
        .preferredColorScheme(.dark)
        .tint(Obsidian.text)
        .sheet(isPresented: $showingLogin) {
            LoginSheetView(authManager: authManager, textScale: viewModel.textScale)
        }
    }

    // Regions that get the gaussian blur laid over the dither.
    private var calmMask: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: railW)
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.black)
                .frame(width: open ? sidebarW - 8 : 0)
                .opacity(open ? 1 : 0)
                .padding(.vertical, 36)
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.black)
                .padding(.vertical, 28)
                .padding(.horizontal, 30)
        }
        .blur(radius: 34)
    }

    private var detail: some View {
        DetailView(
            viewModel: viewModel,
            authManager: authManager,
            hideManager: hideManager,
            columnVisibility: Binding(
                get: { open ? .all : .detailOnly },
                set: { setOpen($0 != .detailOnly) }
            ),
            onToggleStyle: { controller.toggle() }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(detailIsOpaque ? Obsidian.panel : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Obsidian.hair, lineWidth: 0.5)
                .opacity(detailIsOpaque ? 1 : 0)
        }
        .animation(.easeOut(duration: 0.3), value: detailIsOpaque)
    }

    // Floating capsule, like the collapsed-sidebar reference.
    private var rail: some View {
        VStack {
            VStack(spacing: 4) {
                RailButton(symbol: "sidebar.left", help: open ? "Collapse sidebar" : "Expand sidebar") {
                    setOpen(!open)
                }
                .keyboardShortcut("s", modifiers: [.command, .control])

                Button { viewModel.navigateHome() } label: {
                    Text("y").font(Obsidian.mono(12, .bold))
                        .foregroundStyle(Obsidian.bg)
                        .frame(width: 24, height: 24)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Obsidian.accent))
                }
                .buttonStyle(.plain)
                .padding(.vertical, 4)
                .help("Home")

                RailButton(symbol: "circle.lefthalf.filled", help: "Switch interface style  ⌥⌘T") {
                    controller.toggle()
                }
                RailButton(symbol: "gearshape", help: "Settings") {
                    viewModel.navigateToSettings()
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .background {
                Capsule(style: .continuous).fill(.black.opacity(0.55))
            }
            .overlay { Capsule(style: .continuous).strokeBorder(Obsidian.hair, lineWidth: 0.5) }
            Spacer()
        }
        .padding(.top, 6)
    }
}

private struct RailButton: View {
    let symbol: String
    let help: String
    var action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .light))
                .foregroundStyle(hover ? Obsidian.text : Obsidian.text2)
                .frame(width: 32, height: 32)
                .background(Circle().fill(Obsidian.raised).opacity(hover ? 1 : 0))
                .scaleEffect(hover ? 1.0 : 0.94)
                .animation(.spring(duration: 0.3, bounce: 0.2), value: hover)
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help(help)
    }
}

// MARK: - Sidebar

struct ObsidianSidebar: View {
    @Bindable var viewModel: FeedViewModel
    var authManager: HNAuthManager
    var open: Bool

    @State private var showingLogin = false
    @Namespace private var ns

    private var s: Double { viewModel.textScale }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            filters
            searchField
            Hairline().padding(.horizontal, 18)
            storyList
        }
        .padding(.top, 4)
        // Choreography: content trails the width spring on open, leads it on close.
        .opacity(open ? 1 : 0)
        .offset(x: open ? 0 : -28)
        .blur(radius: open ? 0 : 8)
        .animation(open ? .easeOut(duration: 0.42).delay(0.10) : .easeIn(duration: 0.16), value: open)
        .allowsHitTesting(open)
        .sheet(isPresented: $showingLogin) {
            LoginSheetView(authManager: authManager, textScale: viewModel.textScale)
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Button { viewModel.navigateHome() } label: {
                HStack(spacing: 7) {
                    Text("y").font(Obsidian.mono(11, .bold))
                        .frame(width: 16, height: 16)
                        .foregroundStyle(Obsidian.bg)
                        .background(RoundedRectangle(cornerRadius: 3).fill(Obsidian.accent))
                    Text("hacker news").font(Obsidian.ui(13, .medium))
                        .foregroundStyle(Obsidian.text)
                }
            }
            .buttonStyle(.plain)
            Spacer()
            if authManager.isLoggedIn {
                TextAction(title: "\(authManager.username.lowercased()) · \(authManager.karma)") {
                    if let url = URL(string: "https://news.ycombinator.com/user?id=\(authManager.username)") {
                        viewModel.navigateToProfile(url: url)
                    }
                }
            } else {
                TextAction(title: "login") { showingLogin = true }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 10) {
            FlowLayout(hSpacing: 14, vSpacing: 6) {
                ForEach(HNContentType.allCases.filter { !$0.requiresAuth || viewModel.loggedInUsername != nil }) { type in
                    TextAction(title: type.displayName.lowercased(), active: viewModel.contentType == type) {
                        viewModel.contentType = type
                    }
                }
            }
            HStack(spacing: 14) {
                ForEach(HNDisplaySort.allCases) { sort in
                    TextAction(title: sort.displayName.lowercased(), active: viewModel.displaySort == sort) {
                        viewModel.displaySort = sort
                    }
                }
                Text("/").font(Obsidian.mono(10)).foregroundStyle(Obsidian.text3)
                ForEach(HNDateRange.allCases) { range in
                    TextAction(title: shortRange(range), active: viewModel.dateRange == range) {
                        viewModel.dateRange = range
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 14)
    }

    private func shortRange(_ r: HNDateRange) -> String {
        switch r {
        case .today: "day"
        case .pastWeek: "week"
        case .pastMonth: "month"
        case .allTime: "all"
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 10, weight: .light))
                .foregroundStyle(Obsidian.text3)
            TextField("search", text: $viewModel.searchQuery)
                .textFieldStyle(.plain)
                .font(Obsidian.ui(12.5))
                .foregroundStyle(Obsidian.text)
                .onSubmit { Task { await viewModel.searchStories() } }
            if viewModel.isSearchActive {
                Button { viewModel.clearSearch() } label: {
                    Text("clear").font(Obsidian.mono(10)).foregroundStyle(Obsidian.text2)
                }
                .buttonStyle(.plain)
                .transition(.opacity)
            }
        }
        .animation(Obsidian.quick, value: viewModel.isSearchActive)
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var storyList: some View {
        if let error = viewModel.errorMessage, viewModel.stories.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("failed to load").font(Obsidian.ui(13, .medium)).foregroundStyle(Obsidian.text)
                Text(error).font(Obsidian.mono(10)).foregroundStyle(Obsidian.text2)
                TextAction(title: "retry") { Task { await viewModel.loadFeed() } }
            }
            .padding(18)
            Spacer()
        } else {
            let stories = viewModel.visibleStories
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(stories.enumerated()), id: \.element.id) { index, item in
                        let selected = viewModel.selectedStory?.id == item.id
                        ObsidianRow(item: item, rank: index + 1, scale: s, selected: selected)
                            .contentShape(Rectangle())
                            .onTapGesture { viewModel.navigate(to: item) }
                            .storyContextMenu(item, viewModel: viewModel, authManager: authManager, showLogin: $showingLogin)
                            .onAppear { Task { await viewModel.loadMoreIfNeeded(currentItem: item) } }
                    }
                    if viewModel.isLoading && !viewModel.stories.isEmpty {
                        Text("loading…").font(Obsidian.mono(10)).foregroundStyle(Obsidian.text3)
                            .padding(18)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.never)
        }
    }
}

// MARK: - Rows

struct ObsidianRow: View {
    let item: HNItem
    let rank: Int
    var scale: Double = 1
    var selected: Bool

    @State private var hover = false

    private var meta: String {
        var parts: [String] = []
        if let d = item.displayDomain { parts.append(d) }
        if let sc = item.score { parts.append("\(sc) pts") }
        if let by = item.by { parts.append(by) }
        parts.append(item.timeAgo)
        if let n = item.descendants { parts.append("\(n) replies") }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(item.type == "comment" ? "—" : String(format: "%02d", rank))
                .font(Obsidian.mono(10 * scale))
                .foregroundStyle(selected ? Obsidian.accent : Obsidian.text3)
                .frame(width: 20, alignment: .leading)
                .padding(.top, 3)

            VStack(alignment: .leading, spacing: 6) {
                if item.type == "comment" {
                    if let t = item.storyTitle {
                        Text(t).font(Obsidian.mono(9.5 * scale)).foregroundStyle(Obsidian.text3).lineLimit(1)
                    }
                    Text(item.text?.strippingHTML() ?? "")
                        .font(Obsidian.ui(13 * scale))
                        .foregroundStyle(selected ? Obsidian.text : Obsidian.text.opacity(0.84))
                        .lineLimit(3)
                    Text([item.by, Optional(item.timeAgo)].compactMap { $0 }.joined(separator: " · "))
                        .font(Obsidian.mono(9.5 * scale)).foregroundStyle(Obsidian.text3)
                } else {
                    Text(item.title ?? "Untitled")
                        .font(Obsidian.ui(13.5 * scale, selected ? .medium : .regular))
                        .foregroundStyle(selected ? Obsidian.text : Obsidian.text.opacity(0.84))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                    Text(meta)
                        .font(Obsidian.mono(9.5 * scale))
                        .foregroundStyle(Obsidian.text3)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 10)
        .background {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Obsidian.raised)
                .opacity(selected ? 1 : (hover ? 0.55 : 0))
        }
        .overlay(alignment: .leading) {
            Capsule().fill(Obsidian.accent)
                .frame(width: 2, height: 16)
                .scaleEffect(y: selected ? 1 : 0)
                .offset(x: -1)
        }
        .animation(.spring(duration: 0.34, bounce: 0.12), value: selected)
        .animation(Obsidian.quick, value: hover)
        .onHover { hover = $0 }
    }
}

// MARK: - Home index (editorial)

struct ObsidianIndexView: View {
    @Bindable var viewModel: FeedViewModel
    var authManager: HNAuthManager
    @State private var showingLogin = false

    private var dateLine: String {
        let f = DateFormatter()
        f.dateFormat = "EEE dd MMM yyyy"
        return f.string(from: Date()).lowercased()
    }

    var body: some View {
        let stories = viewModel.visibleStories
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(dateLine + "  ·  \(stories.count) stories")
                        .font(Obsidian.mono(10.5))
                        .foregroundStyle(Obsidian.text3)
                    Text(viewModel.isSearchActive ? "results" : viewModel.contentType.displayName.lowercased())
                        .font(Obsidian.serif(46 * viewModel.textScale, .medium)).tracking(-1.2)
                        .foregroundStyle(Obsidian.text)
                        .contentTransition(.numericText())
                        .animation(.smooth(duration: 0.4), value: viewModel.contentType)
                }
                .padding(.top, 54)
                .padding(.bottom, 34)

                if stories.isEmpty {
                    Text(viewModel.showLoadingIndicator ? "loading…" : "nothing here.")
                        .font(Obsidian.mono(11))
                        .foregroundStyle(Obsidian.text3)
                        .phaseAnimator([0.35, 1.0]) { v, p in v.opacity(viewModel.showLoadingIndicator ? p : 1) } animation: { _ in .easeInOut(duration: 0.9) }
                } else {
                    ForEach(Array(stories.enumerated()), id: \.element.id) { index, story in
                        ObsidianIndexRow(story: story, rank: index + 1, scale: viewModel.textScale)
                            .onTapGesture { viewModel.navigate(to: story) }
                            .storyContextMenu(story, viewModel: viewModel, authManager: authManager, showLogin: $showingLogin)
                            .onAppear { Task { await viewModel.loadMoreIfNeeded(currentItem: story) } }
                    }
                }
            }
            .frame(maxWidth: 700, alignment: .leading)
            .padding(.horizontal, 44)
            .padding(.bottom, 80)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.never)
        .sheet(isPresented: $showingLogin) {
            LoginSheetView(authManager: authManager, textScale: viewModel.textScale)
        }
    }
}

private struct ObsidianIndexRow: View {
    let story: HNItem
    let rank: Int
    var scale: Double

    @State private var hover = false
    @State private var shown = false

    private var meta: String {
        var parts: [String] = []
        if let d = story.displayDomain { parts.append(d) }
        if let sc = story.score { parts.append("\(sc) pts") }
        if let by = story.by { parts.append(by) }
        parts.append(story.timeAgo)
        if let n = story.descendants { parts.append("\(n) replies") }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(spacing: 0) {
            Hairline()
            HStack(alignment: .firstTextBaseline, spacing: 18) {
                Text(String(format: "%02d", rank))
                    .font(Obsidian.mono(10.5 * scale))
                    .foregroundStyle(hover ? Obsidian.accent : Obsidian.text3)
                    .frame(width: 24, alignment: .leading)
                VStack(alignment: .leading, spacing: 9) {
                    Text(story.type == "comment" ? (story.text?.strippingHTML() ?? "") : (story.title ?? "Untitled"))
                        .font(Obsidian.serif(story.type == "comment" ? 16 * scale : 21 * scale, .medium)).tracking(-0.4)
                        .foregroundStyle(hover ? Obsidian.text : Obsidian.text.opacity(0.9))
                        .lineLimit(story.type == "comment" ? 4 : 3)
                        .multilineTextAlignment(.leading)
                    Text(meta)
                        .font(Obsidian.mono(10 * scale))
                        .foregroundStyle(Obsidian.text3)
                        .lineLimit(1)
                }
                Spacer(minLength: 12)
                Text("↗")
                    .font(Obsidian.mono(12))
                    .foregroundStyle(Obsidian.text2)
                    .opacity(hover ? 1 : 0)
                    .offset(x: hover ? 0 : -6, y: hover ? 0 : 4)
            }
            .padding(.vertical, 20)
        }
        .contentShape(Rectangle())
        .offset(x: hover ? 4 : 0)
        .animation(.spring(duration: 0.38, bounce: 0.15), value: hover)
        .onHover { hover = $0 }
        .opacity(shown ? 1 : 0)
        .offset(y: shown ? 0 : 10)
        .onAppear {
            withAnimation(.easeOut(duration: 0.55).delay(rank <= 12 ? Double(rank) * 0.035 : 0)) { shown = true }
        }
    }
}

// MARK: - Shared bits

extension View {
    func storyContextMenu(_ item: HNItem, viewModel: FeedViewModel, authManager: HNAuthManager, showLogin: Binding<Bool>) -> some View {
        contextMenu {
            Button {
                viewModel.toggleBookmark(item)
            } label: {
                Label(viewModel.isBookmarked(item) ? "Remove Bookmark" : "Bookmark", systemImage: viewModel.isBookmarked(item) ? "bookmark.fill" : "bookmark")
            }
            Button {
                if authManager.isLoggedIn {
                    Task {
                        if viewModel.isHidden(item) { await viewModel.unhideStory(item) }
                        else { await viewModel.hideStory(item) }
                    }
                } else {
                    showLogin.wrappedValue = true
                }
            } label: {
                Label(viewModel.isHidden(item) ? "Unhide" : "Hide", systemImage: viewModel.isHidden(item) ? "eye" : "eye.slash")
            }
            Divider()
            if let url = item.displayURL ?? Optional(item.commentsURL) {
                ShareLink(item: url) { Label("Share", systemImage: "square.and.arrow.up") }
                Button { NSWorkspace.shared.open(url) } label: { Label("Open in Browser", systemImage: "safari") }
            }
        }
    }
}

struct FlowLayout: Layout {
    var hSpacing: CGFloat = 12
    var vSpacing: CGFloat = 6

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxW: CGFloat = 0
        for sv in subviews {
            let sz = sv.sizeThatFits(.unspecified)
            if x > 0, x + sz.width > width { x = 0; y += rowH + vSpacing; rowH = 0 }
            frames.append(CGRect(x: x, y: y, width: sz.width, height: sz.height))
            x += sz.width + hSpacing
            rowH = max(rowH, sz.height)
            maxW = max(maxW, x - hSpacing)
        }
        return (frames, CGSize(width: maxW, height: y + rowH))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let r = arrange(bounds.width, subviews)
        for (sv, f) in zip(subviews, r.frames) {
            sv.place(at: CGPoint(x: bounds.minX + f.minX, y: bounds.minY + f.minY), proposal: .unspecified)
        }
    }
}
