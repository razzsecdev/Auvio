import AuvioCore
import SwiftUI
import XCTest
@testable import Auvio

/// Real SwiftUI layouts on a simulated window, using a local tone and synthetic artwork.
/// These records never rely on a personal music account or a network response.
@MainActor
final class ListeningLayoutTests: XCTestCase {
    private var tablet: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    func testOnlyTheProfileFloatsWhenHomeScrolls() async throws {
        await enableAccessibilityTree()
        let harness = PlayerHarness(test: self)
        let app = makeAppModel(self, settings: harness.settings)
        let song = try track(harness)
        let item = ShelfItem(title: "After Hours", subtitle: "Playlist", thumbnailUrl: song.thumbnailUrl,
                             videoId: nil, browseId: "VLPLafterHours")
        let album = ShelfItem(title: "A quiet start", subtitle: "Album", thumbnailUrl: song.thumbnailUrl,
                              videoId: nil, browseId: "MPREb_morning")
        let catalog = ScriptedCatalog()
        catalog.homeAnswer = {
            HomeFeed(shelves: ["For you", "New releases", "Playlists", "From the archives"].map {
                HomeShelf(title: $0, items: [item, album])
            }, continuation: nil)
        }
        let feed = HomeFeedModel(supplementIds: [])
        await feed.load(catalog, listener: app.accounts.listenerKey, signedIn: false)
        harness.player.play([song], startAt: 0)
        let screen = RootTabView(homeFeed: feed)
            .nowPlayingEnvironment(app: app, harness: harness)
            .environment(\.colorScheme, .dark)
            .environment(\.auvioMaterialOnly, true)
        let size = tablet ? CGSize(width: 820, height: 1180) : CGSize(width: 375, height: 667)
        let host = hostInScene(screen, test: self, size: size)
        let view = try XCTUnwrap(host.viewIfLoaded)
        func profile() -> NSObject? {
            view.dockElement("topBar.account", buttonLabel: "Auvio, \(L10n.profiles)")
        }
        func feedScroll() -> UIScrollView? {
            view.allSubviews.compactMap { $0 as? UIScrollView }.first {
                $0.bounds.height > 200 && $0.contentSize.height > $0.bounds.height + 160
            }
        }
        await waitUntil("Home has enough content to scroll") { feedScroll() != nil }
        try await capture(view, named: "Home")
        let before = try XCTUnwrap(profile()).accessibilityFrame
        XCTAssertGreaterThanOrEqual(before.width, 44)
        XCTAssertFalse(view.allSubviews.contains { $0 is UINavigationBar && !$0.isHidden && $0.alpha > 0 })
        let scroll = try XCTUnwrap(feedScroll())
        let start = scroll.contentOffset.y
        scroll.setContentOffset(CGPoint(x: 0, y: start + 160), animated: false)
        try await capture(view, named: "Scrolled")
        XCTAssertGreaterThan(scroll.contentOffset.y, start + 100)
        let after = try XCTUnwrap(profile()).accessibilityFrame
        XCTAssertEqual(after.midY, before.midY, accuracy: 1)
        XCTAssertEqual(after.midX, before.midX, accuracy: 1)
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
