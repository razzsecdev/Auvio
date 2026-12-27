import AuvioCore
import InnerTube
import PlaybackQueue
import SwiftUI
import Perception

/// Home (ports ui/screens/HomeScreen.kt and how MainActivity.kt places it on the Home tab).
///
/// The wordmark scrolls with the feed while the profile floats at its trailing edge.
/// Recent listening leads when available. The first discovery shelf is editorial,
/// followed by compact cards. The account and feed refresh independently.
///
/// Tapping a song card plays it as a one-off (MainActivity's `playRadio`: it plays, the listener's
/// queue follows, AutoPlay carries on); tapping any other card opens its page. Holding a card opens
/// the song or album/playlist menu (none for artists).
struct HomeScreen: View {
    @RequiredEnvironment(\.auvioAppModel) private var model
    @RequiredEnvironment(\.auvioSettings) private var settings
    @State private var feed: HomeFeedModel
    private let dockTop: CGFloat?

    @MainActor init(feed: HomeFeedModel? = nil, dockTop: CGFloat? = nil) {
        _feed = State(initialValue: feed ?? HomeFeedModel())
        self.dockTop = dockTop
    }
    /// The shelves on screen (by `feedKey`), so paging only runs while the tail is in view.
    @State private var onScreen: Set<String> = []
    @State private var headerHeight: CGFloat?
    @ScaledMetric(relativeTo: .title2) private var sectionHeadingSpace: CGFloat = 66

    var body: some View {
        WithPerceptionTracking {

        let state = feed.state
        TrackedGeometryReader { proxy in
            // NavigationStack can let a scroll view extend behind its safe-area inset.
            // Compare the two fixed edges, so scrolling never changes the card size.
            let feedBounds = proxy.frame(in: .global)
            let visibleHeight = min(feedBounds.maxY, dockTop ?? .infinity) - feedBounds.minY
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        AuvioMasthead()
                            .padding(.top, 8)
                            .padding(.trailing, 60)
                        if !model.accounts.isSignedIn {
                            SignInBanner { model.router.present(.googleSignIn) }
                                .padding(.bottom, 8)
                        }
                    }
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { headerHeight = $0 }
                    // Each state gets a container of its own. The shell's version switched states
                    // inside one LazyVStack, skeletons as `ForEach(0..<4, id: \.self)` and shelves as
                    // `ForEach(…, id: \.offset)`: the same ids, so the lazy stack kept the skeleton
                    // rows it already had and Home stayed on its skeleton over a loaded feed.
                    switch state {
                    case .loading:
                        VStack(alignment: .leading, spacing: 0) {
                            if feed.recentlyPlayedLoading {
                                RecentsSkeleton(listLayout: settings.homeRecentsViewType == .list, width: proxy.size.width)
                                // Recents owns the leading layout while it loads, so the feed
                                // behind it starts with ordinary shelves rather than a hero.
                                FeedSkeleton(firstIsHero: false, width: proxy.size.width)
                            } else {
                                FeedSkeleton(width: proxy.size.width)
                            }
                        }
                        .transition(.opacity)
                    case .error(let message):
                        BrowseMessage(message: message, actionTitle: L10n.retry) { reload() }
                        // The feed needs a connection; what's already on the device doesn't.
                        Button(DownloadsText.offlineBackup) { model.router.open(.offlineBackup) }
                            .buttonStyle(.borderedProminent)
                            .buttonBorderShape(.capsule)
                            .frame(maxWidth: .infinity)
                            .accessibilityIdentifier("home.offlineBackup")
                    case .success(let shelves):
                        shelfList(shelves, width: proxy.size.width)
                    }
                }
                .auvioTabContent()
                .environment(\.homeHeroHeightLimit, visibleHeight
                    - (headerHeight ?? (model.accounts.isSignedIn ? 76 : 128)) - sectionHeadingSpace)
            }
            .coordinateSpace(name: "home.feed")
            .overlay(alignment: .topTrailing) {
                TopBarAccountButton(floating: true)
                    .padding(.top, 8)
                    .padding(.trailing, AppTheme.gutter)
                    .accessibilitySortPriority(1)
            }
            .refreshable {
                await feed.refresh(model.repository, listener: model.accounts.listenerKey, signedIn: model.accounts.isSignedIn)
            }
        }
        .background(AuvioCanvas(tab: .home))
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            #if DEBUG
            if BrowseDebugLaunch.take("explore") != nil || BrowseDebugLaunch.target == "moodGenre" {
                model.router.select(.explore)
            } else if let query = BrowseDebugLaunch.take("search:") {
                model.router.select(.search)
                model.router.pendingSearch = AppRouter.PendingSearch(query: query, play: false)
            } else if BrowseDebugLaunch.target?.hasPrefix("typing:") == true {
                model.router.select(.search)
            } else if BrowseDebugLaunch.take("recents") != nil {
                for song in BrowseDebugLaunch.sampleRecents { model.searchHistory.record(SearchHistoryEntity(song: song)) }
                model.searchHistory.record(SearchHistoryEntity(item: BrowseItem(
                    browseId: "UC_kRDKYrUlrbtrSiyu5Tflg", title: "Daft Punk", subtitle: "", thumbnailUrl: nil, type: .artist)))
                model.router.select(.search)
            }
            #endif
        }
        .task(id: model.accounts.listenerKey) {
            // A different listener (sign-in, profile switch, sign-out) gets their own feed.
            guard !feed.isLoaded(for: model.accounts.listenerKey) else { return }
            reload()
        }
        // A container: without this the screen identifier lands on every child and hides theirs.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.home")

        }
    }

    private func shelfList(_ shelves: [HomeShelf], width: CGFloat) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            if feed.recentlyPlayedLoading {
                RecentsSkeleton(listLayout: settings.homeRecentsViewType == .list, width: width)
            }
            // Keyed by position and title, like HomeScreen.kt's `shelf.title + index`.
            ForEach(Array(shelves.enumerated()), id: \.element.feedKey) { index, shelf in
                shelfView(index: index, shelf: shelf, width: width, hasRecents: shelves.first?.title.caseInsensitiveCompare(Self.recentsTitle) == .orderedSame)
                    .onAppear {
                        onScreen.insert(shelf.feedKey)
                        // Re-checked for every shelf that comes into view rather than on the edge
                        // of "the tail is visible": a page that appends a shelf or two leaves the
                        // list still near its end, and must ask again (HomeScreen.kt).
                        loadMoreIfNearEnd()
                    }
                    .onDisappear { onScreen.remove(shelf.feedKey) }
                    .prefetchingShelfCovers(after: index, in: shelves)
            }
            if feed.loadingMore {
                ShelfCardsSkeleton()
            }
        }
        .auvioOnChange(of: feed.loadingMore) { _, busy in
            // A page that settled with the tail still on screen asks for the next one straight
            // away (HomeScreen.kt restarts its check on `loadingMore`). Only with the tail in view:
            // asking whenever a page settled would walk the whole feed with the reader at the top.
            if !busy { loadMoreIfNearEnd() }
        }
    }

    @ViewBuilder
    private func shelfView(index: Int, shelf: HomeShelf, width: CGFloat, hasRecents: Bool) -> some View {
        let open: (ShelfItem) -> Void = { item in openItem(item, shelfTitle: shelf.title) }
        if index == 0 && shelf.title.caseInsensitiveCompare(Self.recentsTitle) == .orderedSame {
            RecentShelf(shelf: shelf, width: width, onOpen: open, onMenu: openMenu)
        } else if index == (hasRecents ? 1 : 0) {
            // The loading skeleton already owns the hero slot until Recents lands.
            HeroShelf(shelf: shelf, width: width, onOpen: open, onMenu: openMenu)
        } else {
            HomeShelfRow(shelf: shelf, onOpen: open, onMenu: openMenu)
        }
    }

    /// The Recents shelf's title as the repository names it (HomeScreen.kt's `RECENTS_TITLE`).
    static let recentsTitle = "Recents"

    private func reload() {
        let catalog = model.repository
        let listener = model.accounts.listenerKey
        let signedIn = model.accounts.isSignedIn
        onScreen.removeAll()
        // Unstructured, like Android's viewModelScope: leaving the tab mid-load must not cancel
        // the requests and strand the page on its skeleton.
        Task { await feed.load(catalog, listener: listener, signedIn: signedIn) }
    }

    /// HomeScreen.kt's paging check: nothing in flight (a continuation page or a first-page
    /// request), a page left to ask for, and one of the last three shelves on screen.
    private func loadMoreIfNearEnd() {
        guard !feed.loadingMore, feed.continuation != nil, let shelves = feed.state.value else { return }
        guard shelves.suffix(3).contains(where: { onScreen.contains($0.feedKey) }) else { return }
        let catalog = model.repository
        Task { await feed.loadMore(catalog) }
    }

    /// MainActivity's Home `onItemClick`: a song card starts a one-off from itself; any other card
    /// opens its page.
    private func openItem(_ item: ShelfItem, shelfTitle: String) {
        BrowseNavigator(app: model).openCard(item, source: QueueSource(title: shelfTitle, type: .home))
    }

    /// MainActivity's `onShelfLongPress`.
    private func openMenu(_ item: ShelfItem) {
        BrowseNavigator(app: model).openCardMenu(item)
    }
}

extension HomeShelf {
    /// A shelf's identity in a feed: titles are unique there (the feed de-duplicates by title).
    var feedKey: String { title.lowercased() }
}

/// A single sign-in action. When the explanation needs more space it is
/// available in the profile sheet and as a VoiceOver hint.
struct SignInBanner: View {
    let onSignIn: () -> Void

    var body: some View {
        Button(action: onSignIn) {
            HStack(spacing: 12) {
                Image(systemName: "person.badge.plus")
                    .font(.body.weight(.medium))
                        .frame(width: 30, height: 30)
                        .background(AppTab.home.lightSource.opacity(0.22), in: Circle())
                ViewThatFits(in: .horizontal) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.signInYoutubeMusic).font(BrowseFont.title)
                        Text(L10n.personalizedRecommendations)
                            .font(BrowseFont.body)
                            .foregroundStyle(.secondary)
                    }
                    .fixedSize()
                    .padding(.vertical, 8)
                    Text(L10n.signInYoutubeMusic)
                        .font(BrowseFont.title)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.footnote.bold())
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            .frame(minHeight: 44)
            .padding(.horizontal, 14)
            .auvioTile(radius: 22, tint: AppTab.home.lightSource)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, BrowseMetrics.gutter)
        .accessibilityLabel(L10n.signInYoutubeMusic)
        .accessibilityHint(L10n.personalizedRecommendations)
        .accessibilityIdentifier("home.signInBanner")
    }
}

/// Common.kt's `MessageState`: a centred line of text and, optionally, one action under it.
struct BrowseMessage: View {
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        WithPerceptionTracking {

        VStack(spacing: 16) {
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, BrowseMetrics.gutter + 12)
        .padding(.vertical, 48)
        .accessibilityIdentifier("browse.message")

        }
    }
}

private struct AuvioMasthead: View {
    var motion = AuvioMotion()

    var body: some View {
        HStack(spacing: 10) {
            Image("AuvioMark")
                .resizable().scaledToFit()
                .frame(width: 48, height: 48)
                .accessibilityHidden(true)
            Text(verbatim: "Auvio")
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .tracking(-1.3)
                .lineLimit(1)
                .minimumScaleFactor(0.62)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            TopBarDownloadButton()
        }
        .padding(.horizontal, AppTheme.gutter)
        .padding(.bottom, 14)
        .modifier(MastheadScale(enabled: motion.enabled))
    }
}

private struct MastheadScale: ViewModifier {
    let enabled: Bool
    @State private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content.scaleEffect(enabled ? scale : 1, anchor: .leading)
            .onGeometryChange(for: CGFloat.self, of: { proxy in
                let y = proxy.frame(in: .named("home.feed")).minY
                return max(0.82, min(1, 1 + y / 260))
            }) { scale = $0 }
    }
}
