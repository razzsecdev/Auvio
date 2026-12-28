import AuvioCore
import SwiftUI
import XCTest
@testable import Auvio

/// Real SwiftUI layouts on a simulated window, using a local tone and synthetic artwork.
/// These records never rely on a personal music account or a network response.
@MainActor
final class ListeningLayoutTests: XCTestCase {
    private var tablet: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    func testSlidingDockRespectsDirectionEdgesAndUnmeasuredWidths() {
        let tabs = AppTab.allCases
        for (index, tab) in tabs.enumerated() {
            let center = (CGFloat(index) + 0.5) * 320 / CGFloat(tabs.count)
            XCTAssertEqual(DockSlide.destination(at: center, width: 320, rtl: false), tab)
            XCTAssertEqual(DockSlide.destination(at: 320 - center, width: 320, rtl: true), tab)
        }
        XCTAssertEqual(DockSlide.destination(at: -30, width: 365, rtl: false), tabs.first)
        XCTAssertEqual(DockSlide.destination(at: 365, width: 365, rtl: false), tabs.last)
        XCTAssertEqual(DockSlide.destination(at: 390, width: 365, rtl: true), tabs.first)
        XCTAssertNil(DockSlide.destination(at: 120, width: 0, rtl: false))
        XCTAssertNil(DockSlide.destination(at: .nan, width: 390, rtl: true))
    }

    func testHomeShortcutsLeaveRoomForTitles() {
        for width: CGFloat in [320, 375, 414, 600, 820, 1024] {
            let card = RecentGrid.tileWidth(in: width, largeText: false)
            XCTAssertGreaterThanOrEqual(card, 150)
            XCTAssertLessThanOrEqual(card + 2 * BrowseMetrics.gutter, width)
            XCTAssertEqual(RecentGrid.tileWidth(in: width, largeText: true), width - 2 * BrowseMetrics.gutter)
        }
    }
    func testDockIconsResolveOnTheInstalledSystem() {
        for selected in [false, true] {
            let names = AppTab.allCases.map { $0.dockSymbol(selected: selected) }
            XCTAssertEqual(Set(names).count, AppTab.allCases.count)
            for symbol in names {
                XCTAssertNotNil(UIImage(systemName: symbol), "Missing dock symbol \(symbol)")
            }
        }
    }
    func testLeadCardAdaptsToShortAndTallViewports() {
        let layouts: [(CGFloat, CGFloat)] = [(375, 281), (414, 389), (440, 510), (820, 818)]
        for (width, heightLimit) in layouts {
            let size = BrowseMetrics.heroCardSize(width, heightLimit: heightLimit)
            XCTAssertLessThanOrEqual(size.height, heightLimit)
            XCTAssertLessThan(size.width, size.height)
            XCTAssertLessThan(size.width + 2 * BrowseMetrics.gutter, width)
            XCTAssertLessThanOrEqual(size.width, 320)
        }
        let tablet = BrowseMetrics.heroCardSize(820, heightLimit: 818)
        XCTAssertEqual(tablet.width, 320)
        XCTAssertEqual(tablet.height, 320 / BrowseMetrics.heroCardRatio, accuracy: 0.01)
    }

    func testOnlyTheProfileFloatsWhenHomeScrolls() async throws {
        let size = tablet ? CGSize(width: 820, height: 1180) : CGSize(width: 375, height: 667)
        try await checkHome(size: size, glass: true)
    }

    func testHomeWithStandardNavigationKeepsTheFirstCardVisible() async throws {
        let size = tablet ? CGSize(width: 1180, height: 820) : CGSize(width: 414, height: 736)
        try await checkHome(size: size, glass: false)
    }

    private func checkHome(size: CGSize, glass: Bool) async throws {
        await enableAccessibilityTree()
        let harness = PlayerHarness(test: self)
        let app = makeAppModel(self, settings: harness.settings)
        let song = try track(harness)
        let item = ShelfItem(title: "After Hours", subtitle: "Playlist", thumbnailUrl: song.thumbnailUrl,
                             videoId: nil, browseId: "VLPLafterHours")
        let album = ShelfItem(title: "A quiet start", subtitle: "Album", thumbnailUrl: song.thumbnailUrl,
                              videoId: nil, browseId: "MPREb_morning")
        let last = ShelfItem(title: "Last in the feed", subtitle: "Album", thumbnailUrl: song.thumbnailUrl,
                             videoId: nil, browseId: "MPREb_last")
        let catalog = ScriptedCatalog()
        catalog.homeAnswer = {
            let sections = [("For you", item), ("New releases", ShelfItem(title: "Night drive", subtitle: "Single",
                thumbnailUrl: song.thumbnailUrl, videoId: nil, browseId: "MPREb_night")),
                ("Playlists", ShelfItem(title: "Soft focus", subtitle: "Playlist", thumbnailUrl: song.thumbnailUrl,
                    videoId: nil, browseId: "VLPLfocus")), ("From the archives", last)]
            return HomeFeed(shelves: sections.enumerated().map { index, section in
                var companion = album
                if index > 0 {
                    companion.title = "Session \(index)"
                    companion.browseId = "MPREb_session\(index)"
                }
                return HomeShelf(title: section.0, items: [section.1, companion])
            }, continuation: nil)
        }
        let feed = HomeFeedModel(supplementIds: [])
        await feed.load(catalog, listener: app.accounts.listenerKey, signedIn: false)
        harness.player.play([song], startAt: 0)
        let suite = "auvio.home.layout.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.set(glass, forKey: "appearance.liquidGlass")
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let screen = RootTabView(homeFeed: feed)
            .nowPlayingEnvironment(app: app, harness: harness)
            .environment(\.colorScheme, glass ? .dark : .light)
            .environment(\.auvioMaterialOnly, glass)
            .defaultAppStorage(defaults)
        let host = hostInScene(screen, test: self, size: size)
        let view = try XCTUnwrap(host.viewIfLoaded)
        func profile() -> NSObject? {
            view.dockElement("topBar.account", buttonLabel: "Auvio, \(L10n.profiles)")
        }
        await waitUntil("Home has enough content to scroll") { self.verticalScroll(in: view) != nil }
        await waitUntil("The fixture is playing") { harness.engine.isPlaying }
        let cover = try XCTUnwrap(song.thumbnailUrl.flatMap { URL(string: $0) })
        let artwork = await ArtworkImageCache.shared.image(for: cover, pixels: ArtworkSize.card)
        XCTAssertNotNil(artwork)
        try await capture(view, named: glass ? "Home" : "HomeStandard")
        let card = try XCTUnwrap(view.dockElement(buttonLabel: item.title))
        let mini = try XCTUnwrap(view.accessibilityParent(ofLabel: L10n.widgetNext))
        let expandedTop = mini.accessibilityFrame.minY
        XCTAssertGreaterThan(card.accessibilityFrame.height, 160)
        XCTAssertLessThanOrEqual(card.accessibilityFrame.maxY, mini.accessibilityFrame.minY,
                                 "The first recommendation should be readable above the player")
        let signIn = try XCTUnwrap(view.dockElement("home.signInBanner", buttonLabel: L10n.signInYoutubeMusic))
        XCTAssertGreaterThanOrEqual(signIn.accessibilityFrame.height, 44)
        let scroll = try XCTUnwrap(verticalScroll(in: view))
        if glass {
            let before = try XCTUnwrap(profile()).accessibilityFrame
            XCTAssertGreaterThanOrEqual(before.width, 44)
            XCTAssertFalse(view.allSubviews.contains { $0 is UINavigationBar && !$0.isHidden && $0.alpha > 0 })
            let start = scroll.contentOffset.y
            scroll.setContentOffset(CGPoint(x: 0, y: start + 160), animated: false)
            try await capture(view, named: "Scrolled")
            XCTAssertGreaterThan(scroll.contentOffset.y, start + 100)
            let after = try XCTUnwrap(profile()).accessibilityFrame
            XCTAssertEqual(after.midY, before.midY, accuracy: 1)
            XCTAssertEqual(after.midX, before.midX, accuracy: 1)
        }
        try await scrollToEnd(scroll, in: view)
        try await capture(view, named: glass ? "HomeEnd" : "HomeStandardEnd")
        let finalCard = try XCTUnwrap(view.dockElement(buttonLabel: last.title))
        let player = try XCTUnwrap(view.accessibilityParent(ofLabel: L10n.widgetNext))
        XCTAssertGreaterThan(finalCard.accessibilityFrame.height, 80)
        XCTAssertLessThanOrEqual(finalCard.accessibilityFrame.maxY, player.accessibilityFrame.minY,
                                 "The final recommendation should scroll clear of the player")
        if glass {
            XCTAssertGreaterThan(player.accessibilityFrame.minY, expandedTop + 30,
                                 "The glass tabs should fold away when deep in a feed")
            scroll.setContentOffset(CGPoint(x: 0, y: -scroll.adjustedContentInset.top), animated: false)
            await waitUntil("All five tabs are back after scrolling home") {
                view.dockElement(AppTab.library.accessibilityID, buttonLabel: AppTab.library.title) != nil
            }
        }
    }

    func testExploreLastCategoryClearsThePlayer() async throws { try await checkEnd(of: .explore) }
    func testRadioLastCategoryClearsThePlayer() async throws { try await checkEnd(of: .radio) }
    func testLibraryLastCardClearsThePlayer() async throws { try await checkEnd(of: .library) }
    func testSearchLastRemoveButtonClearsThePlayer() async throws { try await checkEnd(of: .search) }

    func testExploreEndWithStandardTabs() async throws { try await checkEnd(of: .explore, glass: false) }
    func testRadioEndWithStandardTabs() async throws { try await checkEnd(of: .radio, glass: false) }
    func testLibraryEndWithStandardTabs() async throws { try await checkEnd(of: .library, glass: false) }
    func testSearchEndWithStandardTabs() async throws { try await checkEnd(of: .search, glass: false) }

    /// Each test opens the real tab stack with enough offline content to scroll on an iPad.
    private func checkEnd(of tab: AppTab, glass: Bool = true) async throws {
        await enableAccessibilityTree()
        let harness = PlayerHarness(test: self)
        let app = makeAppModel(self, settings: harness.settings)
        let song = try track(harness)
        let explore = ExploreModel()
        let title = "After midnight"
        let lastLabel: String
        switch tab {
        case .explore, .radio:
            let moods = (1...56).map { index in
                MoodGenre(title: index == 56 ? title : "Mix \(index)", browseId: "category",
                          params: "m\(index)", thumbnailUrl: song.thumbnailUrl)
            }
            let catalog = ScriptedCatalog()
            catalog.moodsAnswer = { [MoodGenreSection(title: "Moods", items: moods)] }
            await explore.load(catalog)
            lastLabel = title
        case .library:
            let service = FakeCollectionsService()
            let shelves = (1...6).map { index in
                let item = ShelfItem(title: index == 6 ? title : "Volume \(index)", subtitle: "",
                                     thumbnailUrl: song.thumbnailUrl, videoId: nil, browseId: "MPREb_\(index)")
                return HomeShelf(title: "Collection \(index)", items: [item])
            }
            service.libraryPage = LibraryPage(likedSongs: [], librarySongs: [], shelves: shelves)
            let store = CollectionsStore(service: service, likeState: app.likeState)
            CollectionsStore.install(store, for: app)
            await store.loadLibraryIfNeeded()
            lastLabel = title
        case .search:
            for index in 0..<20 {
                let recent = Song(videoId: "recent\(index)", title: index == 0 ? title : "Track \(index)",
                                  artist: song.artist, thumbnailUrl: song.thumbnailUrl)
                app.searchHistory.record(SearchHistoryEntity(song: recent))
            }
            lastLabel = L10n.recentSearchRemove(title)
        case .home:
            return XCTFail("Home has a dedicated first and last shelf test")
        }
        app.router.select(tab)
        harness.player.play([song], startAt: 0)
        let suite = "auvio.tab.layout.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.set(glass, forKey: "appearance.liquidGlass")
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let root = RootTabView(explore: explore)
            .nowPlayingEnvironment(app: app, harness: harness)
            .environment(\.colorScheme, tab == .library || tab == .explore ? .light : .dark)
            .environment(\.auvioMaterialOnly, true)
            .defaultAppStorage(defaults)
        let size = tablet ? CGSize(width: 820, height: 820) : CGSize(width: 414, height: 736)
        let host = hostInScene(root, test: self, size: size)
        let view = try XCTUnwrap(host.viewIfLoaded)
        await waitUntil("\(tab) shows a scrollable feed") { self.verticalScroll(in: view) != nil }
        let name = String(describing: tab).capitalized + (glass ? "" : "Standard")
        try await capture(view, named: name)
        if tab == .search { view.endEditing(true) }
        let scroll = try XCTUnwrap(verticalScroll(in: view))
        try await scrollToEnd(scroll, in: view)
        try await capture(view, named: name + "End")
        let item = try XCTUnwrap(view.dockElement(buttonLabel: lastLabel), "\(tab) is missing \(lastLabel)")
        let mini = try XCTUnwrap(view.accessibilityParent(ofLabel: L10n.widgetNext))
        XCTAssertGreaterThanOrEqual(item.accessibilityFrame.height, 44)
        XCTAssertGreaterThan(item.accessibilityFrame.maxY, scroll.accessibilityFrame.minY)
        XCTAssertLessThanOrEqual(item.accessibilityFrame.maxY, mini.accessibilityFrame.minY,
                                 "\(name) should scroll the final item above the player")
        if glass && tab == .search {
            let expand = try XCTUnwrap(view.dockElement("dock.expand", buttonLabel: tab.title))
            XCTAssertTrue(expand.accessibilityActivate())
            await waitUntil("The expanded dock returns at the end of Search") {
                view.dockElement(AppTab.library.accessibilityID, buttonLabel: AppTab.library.title) != nil
            }
            try await scrollToEnd(scroll, in: view)
            let last = try XCTUnwrap(view.dockElement(buttonLabel: lastLabel))
            let expanded = try XCTUnwrap(view.accessibilityParent(ofLabel: L10n.widgetNext))
            XCTAssertLessThanOrEqual(last.accessibilityFrame.maxY, expanded.accessibilityFrame.minY,
                                     "Search must update clearance when the full dock returns")
        }
    }

    func testLastSettingsLinkIsAboveTheExpandedDock() async throws {
        await enableAccessibilityTree()
        let harness = PlayerHarness(test: self)
        let app = makeAppModel(self, settings: harness.settings)
        app.router.open(.settings)
        let suite = "auvio.settings.layout.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.set(true, forKey: "appearance.liquidGlass")
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let root = RootTabView()
            .nowPlayingEnvironment(app: app, harness: harness)
            .environment(\.auvioMaterialOnly, true)
            .defaultAppStorage(defaults)
        let size = tablet ? CGSize(width: 820, height: 820) : CGSize(width: 375, height: 667)
        let host = hostInScene(root, test: self, size: size)
        let view = try XCTUnwrap(host.viewIfLoaded)
        func settingsList() -> UICollectionView? {
            view.allSubviews.compactMap { $0 as? UICollectionView }.first {
                $0.contentSize.height > $0.bounds.height + 500
            }
        }
        await waitUntil("The Settings list has loaded") { settingsList() != nil }
        // Playback starts after the navigation stack created the destination.
        harness.player.play([try track(harness)], startAt: 0)
        await waitUntil("Player started from Settings") { harness.engine.isPlaying }
        try await scrollToEnd(XCTUnwrap(settingsList()), in: view)
        try await capture(view, named: "SettingsEnd")
        let lastLink = try XCTUnwrap(view.dockElement(buttonLabel: "Original iOS project"))
        let mini = try XCTUnwrap(view.accessibilityParent(ofLabel: L10n.widgetNext))
        XCTAssertGreaterThanOrEqual(lastLink.accessibilityFrame.height, 44)
        XCTAssertLessThanOrEqual(lastLink.accessibilityFrame.maxY, mini.accessibilityFrame.minY)
        XCTAssertNotNil(view.dockElement(AppTab.library.accessibilityID, buttonLabel: AppTab.library.title))
    }

    private func verticalScroll(in view: UIView) -> UIScrollView? {
        view.allSubviews.compactMap { $0 as? UIScrollView }.first {
            $0.bounds.height > 120 && $0.contentSize.height > $0.bounds.height + 160
        }
    }

    /// A lazy shelf can change its estimated height at the edge. Allow the layout
    /// and the dock transition to settle before taking the next measurement.
    private func scrollToEnd(_ scroll: UIScrollView, in view: UIView) async throws {
        for _ in 0..<3 {
            let end = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
            scroll.setContentOffset(CGPoint(x: 0, y: end), animated: false)
            try await Task.sleep(for: .milliseconds(240))
            view.layoutIfNeeded()
        }
    }

    func testProfileSettingsReachableWithLargeTextAndReducedEffects() async throws {
        await enableAccessibilityTree()
        let harness = PlayerHarness(test: self)
        let app = makeAppModel(self, settings: harness.settings)
        let suite = "auvio.profile.layout.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.set(true, forKey: "reduce_dynamic_blur")
        defaults.set(true, forKey: "reduce_animation")
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let screen = ProfileHub().nowPlayingEnvironment(app: app, harness: harness)
            .environment(\.colorScheme, .dark)
            .environment(\.dynamicTypeSize, .accessibility3)
            .defaultAppStorage(defaults)
        // Large iPhone and narrow iPad split view.
        let size = tablet ? CGSize(width: 350, height: 744) : CGSize(width: 440, height: 956)
        let host = hostInScene(screen, test: self, size: size)
        defer { host.view.window?.isHidden = true }
        let view = try XCTUnwrap(host.viewIfLoaded)
        func scrollingContent() -> UIScrollView? {
            view.allSubviews.compactMap { $0 as? UIScrollView }.first {
                $0.bounds.height > 200 && $0.contentSize.height > 0
            }
        }
        await waitUntil("Large-text profile has laid out its content") { scrollingContent() != nil }
        let scroller = try XCTUnwrap(scrollingContent())
        let end = max(-scroller.adjustedContentInset.top,
                      scroller.contentSize.height - scroller.bounds.height + scroller.adjustedContentInset.bottom)
        scroller.setContentOffset(CGPoint(x: 0, y: end), animated: false)
        try await capture(view, named: "ProfileLargeText")
        let settings = try XCTUnwrap(view.dockElement("profile.settings", buttonLabel: L10n.settings))
        let window = try XCTUnwrap(view.window)
        let screenSpace = try XCTUnwrap(window.windowScene?.screen.coordinateSpace)
        let rect = window.convert(settings.accessibilityFrame, from: screenSpace)
        XCTAssertGreaterThanOrEqual(rect.height, 44)
        XCTAssertGreaterThanOrEqual(rect.minY, 0)
        XCTAssertLessThanOrEqual(rect.maxY, size.height + 1)
    }

    func testProfileAndPlayerActionsStayDistinct() async throws {
        await enableAccessibilityTree()
        let harness = PlayerHarness(test: self)
        let app = makeAppModel(self, settings: harness.settings)
        harness.player.play([try track(harness)], startAt: 0)
        let profile = ProfileHub().nowPlayingEnvironment(app: app, harness: harness)
            .environment(\.colorScheme, .light)
        let profileSize = tablet ? CGSize(width: 540, height: 700) : CGSize(width: 375, height: 667)
        let host = hostInScene(profile, test: self, size: profileSize)
        let view = try XCTUnwrap(host.viewIfLoaded)
        try await capture(view, named: "Profile")
        XCTAssertNotNil(view.dockElement("profile.together", buttonLabel: L10n.listenTogether))
        XCTAssertNotNil(view.dockElement("profile.settings", buttonLabel: L10n.settings))
        host.view.window?.isHidden = true

        let previous = AppSettings.shared.lastPlayerScreen
        defer { AppSettings.shared.lastPlayerScreen = previous }
        AppSettings.shared.lastPlayerScreen = .main
        app.router.nowPlaying.open()
        let screen = NowPlayingScreen().nowPlayingEnvironment(app: app, harness: harness)
            .environment(\.auvioMaterialOnly, true)
        let playerSize = tablet ? CGSize(width: 1180, height: 820) : CGSize(width: 414, height: 736)
        let player = hostInScene(screen, test: self, size: playerSize)
        let stage = try XCTUnwrap(player.viewIfLoaded)
        await waitUntil("Player has opened") { app.router.nowPlaying.fraction == 1 }
        try await capture(stage, named: "Player")
        XCTAssertNil(stage.dockElement("profile.together", buttonLabel: L10n.listenTogether))
        let route = try XCTUnwrap(stage.dockElement("nowPlaying.output", buttonLabel: L10n.audioOutput),
                                  "Output missing from \(stage.renderedLabels)")
        XCTAssertGreaterThanOrEqual(route.accessibilityFrame.height, 44)
        XCTAssertFalse(route.accessibilityValue?.isEmpty ?? true)
        let lyrics = try XCTUnwrap(stage.dockElement("nowPlaying.lyrics", buttonLabel: L10n.openLyrics))
        let queue = try XCTUnwrap(stage.dockElement("nowPlaying.queue", buttonLabel: L10n.upNext))
        for button in [lyrics, queue] {
            XCTAssertGreaterThanOrEqual(button.accessibilityFrame.width, 44)
            XCTAssertGreaterThanOrEqual(button.accessibilityFrame.height, 44)
            XCTAssertFalse(route.accessibilityFrame.intersects(button.accessibilityFrame),
                           "The route picker cannot cover a pane button")
        }
        XCTAssertNil(stage.dockElement("nowPlaying.listenTogether"))
    }

    private func capture(_ view: UIView, named name: String) async throws {
        try await Task.sleep(for: .milliseconds(500))
        view.layoutIfNeeded()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let image = UIGraphicsImageRenderer(bounds: view.bounds, format: format).pngData { _ in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
        let shot = XCTAttachment(data: image, uniformTypeIdentifier: "public.png")
        shot.name = "Auvio-\(name).png"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func track(_ harness: PlayerHarness) throws -> Song {
        var song = try harness.playerSong("mix00000001", seconds: 30)
        song.title = "Morning Light"
        song.artist = "Glass Harbour, Poolside Radio"
        song.artists = [TrackArtist(name: "Glass Harbour", browseId: "UCglass"),
                        TrackArtist(name: "Poolside Radio", browseId: "UCpoolside")]
        let url = harness.directory.appendingPathComponent("artwork.png")
        let cover = UIGraphicsImageRenderer(size: CGSize(width: 192, height: 192)).pngData { context in
            UIColor(red: 0.07, green: 0.09, blue: 0.35, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 192, height: 192))
            for index in 0..<24 {
                let t = CGFloat(index) / 24
                UIColor(hue: 0.78 + t * 0.23, saturation: 0.76, brightness: 0.95, alpha: 1).setStroke()
                let ring = UIBezierPath(ovalIn: CGRect(x: -36 + 110 * t, y: 5 + 75 * t, width: 112, height: 112))
                ring.lineWidth = 2
                ring.stroke()
            }
        }
        try cover.write(to: url)
        song.thumbnailUrl = url.absoluteString
        return song
    }
}
