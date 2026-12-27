import AuvioCore
import SwiftUI
import Perception

// Ports the scaffold of MainActivity.kt: five tabs (FloatingBottomBar), each with its own page
// stack, the mini player riding above the tab bar, the queue-action toast, sheets over everything,
// and Now Playing rising from the mini player.

/// The app's tab shell.
struct RootTabView: View {
    @RequiredEnvironment(\.auvioAppRouter) private var router
    @RequiredEnvironment(\.auvioPlayer) private var player
    @RequiredEnvironment(\.auvioAppModel) private var model
    @RequiredEnvironment(\.auvioSettings) private var settings
    @RequiredEnvironment(\.auvioLikeState) private var likeState
    @RequiredEnvironment(\.auvioSearchHistory) private var searchHistory
    @Environment(\.locale) private var locale
    @Environment(\.layoutDirection) private var layoutDirection
    @AppStorage("appearance.liquidGlass") private var glass = true
    @State private var searchModel = SearchModel()
    @State private var homeFeed: HomeFeedModel
    @State private var explore: ExploreModel
    @State private var downloadsReady = false
    @State private var floatingDock = AuvioDockBounds()
    @State private var compactDock = AuvioDockBounds()
    @State private var browsingDeep = false
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize

    private var condensed: Bool {
        browsingDeep && !voiceOver && !typeSize.isAccessibilitySize && player.currentSong != nil
            && player.notice == nil && router.path(for: router.selectedTab).isEmpty
    }

    @MainActor init(homeFeed: HomeFeedModel? = nil, explore: ExploreModel? = nil) {
        _homeFeed = State(initialValue: homeFeed ?? HomeFeedModel())
        _explore = State(initialValue: explore ?? ExploreModel())
    }

    var body: some View {
        WithPerceptionTracking {

        @Perception.Bindable var router = router
        Group {
            if glass {
                let small = condensed
                TabStack(tab: router.selectedTab, searchModel: searchModel, homeFeed: homeFeed,
                         explore: explore, floatingDock: small && compactDock.height > 0 ? compactDock : floatingDock,
                         expandedTop: floatingDock.top)
                    .id(router.selectedTab)
                    .environment(\.auvioScrollingDeep, $browsingDeep)
                    .auvioOnChange(of: router.selectedTab) { _, _ in browsingDeep = false }
                    .overlay(alignment: .bottom) {
                        WithPerceptionTracking {
                            FloatingDock(tab: router.selectedTab, condensed: small, expand: { browsingDeep = false })
                                .measureDock(small ? $compactDock : $floatingDock)
                        }
                    }
            } else {
                TabView(selection: tabSelection) {
                    ForEach(AppTab.allCases) { tab in
                        TabStack(tab: tab, searchModel: searchModel, homeFeed: homeFeed, explore: explore)
                            .tabItem { Label(tab.title, systemImage: tab.symbol) }
                            .tag(tab)
                    }
                }
            }
        }
        .sheet(item: $router.sheet) { sheet in
            WithPerceptionTracking {
                presented(SheetDestination(sheet: sheet))
            }
        }
        .fullScreenCover(isPresented: router.nowPlaying.presentation) {
            WithPerceptionTracking {
                // Not themed: the player is always dark, and a forced Light theme from here would
                // compete with its own `.preferredColorScheme(.dark)`.
                presented(NowPlayingScreen(), themed: false)
                    // The tabs stay drawn under the player, so pulling it down shows them.
                    .auvioPresentationBackground(.clear)
            }
        }
        .onGeometryChange(for: CGFloat.self, of: { $0.size.height + $0.safeAreaInsets.top + $0.safeAreaInsets.bottom }) {
            router.nowPlaying.travel = $0
        }
        .auvioOnChange(of: player.currentSong == nil) { _, nothingLoaded in
            // The queue was cleared under an open player.
            if nothingLoaded { router.nowPlaying.close() }
        }
        .environment(\.downloadsReady, downloadsReady)
        // The account menu's answer for the identity requests act as (MainViewModel's
        // `loadAccount` after every identity change): the top bar's photo and the account card.
        .task(id: model.accounts.listenerKey) {
            guard model.accounts.isSignedIn, model.accounts.account == nil else { return }
            await model.accounts.refreshAccount()
        }
        .task {
            // AppModel opens the download manager a moment after launch, off the first frame; the
            // top bar's batch indicator reads it only after that.
            try? await Task.sleep(for: .seconds(2.5))
            downloadsReady = true
        }
        #if DEBUG
        .task { openAccountDebugTarget() }
        .dockProbe()
        #endif

        }
    }

    /// A sheet or cover hung from the TabView, given the environment this view reads. On a Mac
    /// (Catalyst) such a presentation does not inherit it, and its first view reading `AppModel`
    /// stops the app. Passed on from what is here rather than rebuilt from `AppModel`, so a host
    /// that wires its own player or settings keeps them.
    private func presented<Content: View>(_ content: Content, themed: Bool = true) -> some View {
        content
            .environment(\.auvioAppModel, model)
            .environment(\.auvioOptionalAppModel, model)
            .environment(\.auvioAppRouter, router)
            .environment(\.auvioPlayer, player).environment(\.auvioOptionalPlayer, player)
            .environment(\.auvioSettings, settings)
            .environment(\.auvioLikeState, likeState)
            .environment(\.auvioSearchHistory, searchHistory)
            .environment(\.locale, locale)
            .environment(\.layoutDirection, layoutDirection)
            // Light and Dark force the theme on presented screens too (Theme.kt).
            .preferredColorScheme(themed ? settings.themeMode.colorScheme : nil)
    }

    #if DEBUG
    /// `-accountOpen …` (AccountDebugLaunch): the account pages open on the Home tab, stacked the
    /// way they are reached (Settings → Account & integrations → Discord).
    private func openAccountDebugTarget() {
        switch AccountDebugLaunch.target {
        case .account, .listenBrainzToken, .lastfmLogin:
            router.open(.settings)
            router.open(.account)
        case .discord, .discordToken, .discordStatus, .discordLogin:
            router.open(.settings)
            router.open(.account)
            router.open(.discord)
        case .profiles: router.present(.profileSwitcher)
        case .signIn: router.present(.googleSignIn)
        case .library: router.selectedTab = .library
        case nil: break
        }
    }
    #endif

    /// Goes through the router so re-selecting a tab pops it to its root and the Search tab
    /// focuses its field.
    private var tabSelection: Binding<AppTab> {
        @Perception.Bindable var observed = router
        let selection = $observed.selectedTab
        return Binding(
            get: { selection.wrappedValue },
            set: { tab in
                if tab != router.selectedTab { Haptics.shared.play(.select) }
                router.select(tab)
            }
        )
    }
}

/// The overlay measures only what it draws. The system tab bar, keyboard and
/// home indicator are already outside its proposed safe area.
struct AuvioDockBounds: Equatable, Sendable {
    let height: CGFloat
    let top: CGFloat?

    init(frame: CGRect = .zero) {
        height = max(0, frame.height.rounded(.up))
        top = height == 0 ? nil : frame.minY.rounded(.down)
    }

    var clearance: CGFloat { height + 16 }
}

private enum AuvioDockKey: EnvironmentKey {
    static let defaultValue = AuvioDockBounds()
}

extension EnvironmentValues {
    var auvioDock: AuvioDockBounds {
        get { self[AuvioDockKey.self] }
        set { self[AuvioDockKey.self] = newValue }
    }
}

private enum TabDepth: Equatable {
    case top, middle, deep
    static let space = "auvio.tabViewport"
}

private struct TabScrollKey: EnvironmentKey {
    static let defaultValue: Binding<Bool>? = nil
}

private extension EnvironmentValues {
    var auvioScrollingDeep: Binding<Bool>? {
        get { self[TabScrollKey.self] }
        set { self[TabScrollKey.self] = newValue }
    }
}

private struct TabContentEnd: ViewModifier {
    @Environment(\.auvioDock) private var dock

    func body(content: Content) -> some View {
        content.padding(.bottom, dock.clearance).auvioTabDepth()
    }
}

private struct TabDepthObserver: ViewModifier {
    @Environment(\.auvioScrollingDeep) private var scrollingDeep

    func body(content: Content) -> some View {
        // Keep the coordinate space and observation inside the navigation
        // host. NavigationStack does not reliably forward scroll preferences.
        content
            .onGeometryChange(for: TabDepth.self, of: { proxy in
                let y = proxy.frame(in: .named(TabDepth.space)).minY
                return y < -200 ? .deep : y > -52 ? .top : .middle
            }) { zone in
                // The gap is larger than the change in dock height. Reaching
                // the end of a short feed cannot repeatedly toggle the dock.
                if zone == .deep { scrollingDeep?.wrappedValue = true }
                if zone == .top { scrollingDeep?.wrappedValue = false }
            }
    }
}

/// Read the live environment on the destination. A navigation push can
/// outlive the set of controls that was visible when the user opened it.
private struct DestinationContentEnd: ViewModifier {
    @Environment(\.auvioDock) private var dock

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: dock.clearance)
                .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

extension View {
    /// Apply inside the vertical scroll view so artwork passes behind the dock.
    func auvioTabContent() -> some View { modifier(TabContentEnd()) }

    /// Observe scrolling separately when the viewport owns the bottom inset.
    func auvioTabDepth() -> some View { modifier(TabDepthObserver()) }

    /// Lists, Forms and the Search reader need the inset on their viewport.
    /// This also works before the scroll content margins API introduced in iOS 17.
    func auvioDestinationInset() -> some View { modifier(DestinationContentEnd()) }

    fileprivate func measureDock(_ bounds: Binding<AuvioDockBounds>) -> some View {
        onGeometryChange(for: AuvioDockBounds.self, of: {
            AuvioDockBounds(frame: $0.frame(in: .global))
        }) { bounds.wrappedValue = $0 }
    }
}

struct TabStack: View {
    let tab: AppTab
    var searchModel: SearchModel?
    var homeFeed: HomeFeedModel?
    var explore: ExploreModel?
    var floatingDock = AuvioDockBounds()
    var expandedTop: CGFloat? = nil
    @State private var nativeAccessory = AuvioDockBounds()
    private var dock: AuvioDockBounds { glass ? floatingDock : nativeAccessory }
    @AppStorage("appearance.liquidGlass") private var glass = true
    @RequiredEnvironment(\.auvioAppRouter) private var router

    var body: some View {
        WithPerceptionTracking {

        let path = router.path(for: tab)
        NavigationStack(path: pathBinding) {
            root
                .coordinateSpace(name: TabDepth.space)
                .appTopBar(TopBarPlacement(tab: tab, route: nil, path: path))
                .navigationDestination(for: AppRoute.self) { route in
                    RouteDestination(route: route)
                        .auvioDestinationInset()
                        .appTopBar(TopBarPlacement(tab: tab, route: route, path: path))
                }
        }
        .environment(\.auvioDock, dock)
        .overlay(alignment: .bottom) {
            if !glass {
                BottomAccessory(tab: tab)
                    .measureDock($nativeAccessory)
            }
        }

        }
    }

    private var pathBinding: Binding<[AppRoute]> {
        @Perception.Bindable var observed = router
        let paths = $observed.paths
        return Binding(get: { paths.wrappedValue[tab] ?? [] }, set: { router.setPath($0, for: tab) })
    }

    @ViewBuilder
    private var root: some View {
        switch tab {
        case .home: HomeScreen(feed: homeFeed, dockTop: expandedTop ?? dock.top)
        case .radio: RadioScreen(feed: homeFeed ?? HomeFeedModel(), explore: explore ?? ExploreModel())
        case .explore: ExploreScreen(feed: homeFeed, explore: explore)
        case .library: LibraryScreen()
        case .search: SearchScreen(search: searchModel)
        }
    }
}

private struct FloatingDock: View {
    let tab: AppTab
    let condensed: Bool
    let expand: () -> Void
    @RequiredEnvironment(\.auvioAppRouter) private var router
    @RequiredEnvironment(\.auvioSettings) private var settings
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var height
    @Namespace private var selection
    @Environment(\.auvioMaterialOnly) private var materialOnly
    @Environment(\.accessibilityReduceTransparency) private var solid
    @Environment(\.colorSchemeContrast) private var contrast

    @ViewBuilder private func selectionBubble(reduceBlur: Bool) -> some View {
        if #available(iOS 26, *), !materialOnly, !reduceBlur, !solid, contrast != .increased, motion.enabled {
            Capsule().fill(.clear)
                .glassEffect(.regular.tint(tab.lightSource.opacity(0.22)).interactive(), in: Capsule())
                .glassEffectID("selected", in: selection)
        } else {
            Capsule()
                .fill(LinearGradient(colors: [
                    .primary.opacity(contrast == .increased ? 0.30 : 0.19),
                    tab.lightSource.opacity(0.25), .primary.opacity(0.10)
                ], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Capsule().strokeBorder(.white.opacity(0.33), lineWidth: 0.8))
                .matchedGeometryEffect(id: "selected", in: selection)
        }
    }

    var motion = AuvioMotion()

    var body: some View {
        WithPerceptionTracking {
            let compact = height == .compact || typeSize.isAccessibilitySize
            let reduceBlur = settings.reduceDynamicBlur
            AuvioGlassGroup(spacing: 6) {
                if condensed {
                    HStack(spacing: 0) {
                        Button(action: expand) {
                            Image(systemName: tab.dockSymbol(selected: true))
                                .font(.system(size: 21, weight: .semibold))
                                .foregroundStyle(.primary)
                                .frame(width: 48, height: 48)
                                .modifier(AuvioGlass(shape: Circle(), reduceBlur: reduceBlur, tint: tab.lightSource, floatingCapsule: true))
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(tab.title)
                        .accessibilityIdentifier("dock.expand")
                        .padding(.leading, 12)
                        MiniPlayer(tab: tab)
                    }
                } else {
                    VStack(spacing: 0) {
                        BottomAccessory(tab: tab)
                        HStack(spacing: 0) {
                            ForEach(AppTab.allCases) { item in
                                Button {
                                    if tab != item { Haptics.shared.play(.select) }
                                    router.select(item)
                                } label: {
                                    VStack(spacing: 3) {
                                        Image(systemName: item.dockSymbol(selected: item == tab))
                                            .font(.system(size: 21, weight: item == tab ? .bold : .medium))
                                            .frame(height: 23)
                                        if !compact {
                                            Text(item.title).font(.system(.caption2, design: .rounded, weight: item == tab ? .bold : .medium))
                                                .lineLimit(1).minimumScaleFactor(0.75)
                                        }
                                    }
                                    .foregroundStyle(Color.primary.opacity(item == tab || contrast == .increased ? 1 : 0.78))
                                    .frame(maxWidth: .infinity, minHeight: compact ? 44 : 48)
                                    .contentShape(Rectangle())
                                    .background {
                                        if item == tab {
                                            selectionBubble(reduceBlur: reduceBlur)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(item.title)
                                .accessibilityIdentifier(item.accessibilityID)
                                .accessibilityAddTraits(item == tab ? .isSelected : [])
                            }
                        }
                        .padding(4)
                        .modifier(AuvioGlass(shape: Capsule(), reduceBlur: reduceBlur, tint: tab.lightSource, floatingCapsule: true))
                        .animation(motion.selection, value: tab)
                        .padding(.horizontal, height == .compact ? 12 : 21)
                    }
                }
            }
            .frame(maxWidth: AppTheme.floatingBarMaxWidth)
            .padding(.bottom, 5)
            .animation(motion.selection, value: condensed)
        }
    }
}

private struct BottomAccessory: View {
    var motion = AuvioMotion()
    let tab: AppTab
    @RequiredEnvironment(\.auvioPlayer) private var player

    var body: some View {
        WithPerceptionTracking {

        VStack(spacing: 8) {
            if let notice = player.notice {
                QueueNoticeView(notice: notice)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: notice.id) {
                        try? await Task.sleep(for: .seconds(2.5))
                        guard player.notice?.id == notice.id else { return }
                        withAnimation(motion.selection) { player.notice = nil }
                    }
            }
            if player.currentSong != nil {
                MiniPlayer(tab: tab)
                    .transition(.move(edge: .bottom))
            }
        }
        .padding(.bottom, player.currentSong == nil && player.notice == nil ? 0 : 5)
        .animation(motion.selection, value: player.notice?.id)
        .animation(motion.selection, value: player.currentSong == nil)

        }
    }
}

/// The screen for a pushed route.
struct RouteDestination: View {
    let route: AppRoute

    var body: some View {
        WithPerceptionTracking {

        switch route {
        case .album(let browseId, let seed), .playlist(let browseId, let seed):
            AlbumPlaylistScreen(browseId: browseId, seed: seed)
        case .artist(let browseId, let seed):
            ArtistScreen(browseId: browseId, seed: seed)
        case .moodGenre(let moodGenre):
            MoodGenreScreen(moodGenre: moodGenre)
        case .history:
            HistoryScreen()
        case .offlineBackup:
            OfflineBackupScreen()
        case .folder(let folder):
            DownloadsScreen(folder: folder)
        case .networkLibrary(let kind):
            NetworkLibraryScreen(kind: kind)
        case .settings:
            SettingsScreen()
        case .equalizer:
            EqualizerScreen()
        case .sources:
            SourcesScreen()
        case .account:
            AccountScreen()
        case .discord:
            DiscordScreen()
        case .listenTogether:
            ListenTogetherScreen()
        case .replay:
            ReplayScreen()
        case .libraryShowAll(let browseId, let title):
            LibraryShowAllScreen(browseId: browseId, title: title)
        }

        }
    }
}

/// The view for a sheet.
struct SheetDestination: View {
    let sheet: AppSheet

    var body: some View {
        WithPerceptionTracking {

        switch sheet {
        case .songActions(let song):
            SongActionsSheet(song: song)
                .presentationDetents([.medium, .large])
        case .browseActions(let item):
            BrowseActionsSheet(item: item)
                .presentationDetents([.medium, .large])
        case .playlistPicker(let songs):
            PlaylistPickerSheet(songs: songs)
                .presentationDetents([.medium, .large])
        case .downloadManager:
            DownloadManagerSheet()
                .presentationDetents([.medium, .large])
        case .lyricsSources:
            LyricsSourcesSheet()
        case .lyricsProvider:
            LyricsProviderSheet()
                .presentationDetents([.medium, .large])
        case .lyricsOffset:
            LyricsOffsetSheet()
                .presentationDetents([.medium])
        case .translationLanguage:
            TranslationLanguageSheet()
        case .profileHub:
            ProfileHub()
                .presentationDetents([.large])
        case .profileSwitcher:
            ProfileSwitcher()
                .presentationDetents([.medium, .large])
        case .googleSignIn:
            // Android covers the whole app; a full-height sheet is the iOS form of an in-app
            // sign-in page, and swiping it down is the back gesture that closed Android's.
            GoogleSignInScreen()
                .presentationDetents([.large])
        case .partyInvite:
            NavigationStack { ListenTogetherScreen() }
        }

        }
    }
}
