import AuvioCore
import InnerTube
import PlaybackPolicy
import StreamResolution
import XCTest
@testable import Auvio

/// The app's real stream wiring (AppModel's resolver configuration, the app's HTTP
/// session, the WebView PoToken provider) against YouTube, in the app process on the simulator.
/// Skipped unless AUVIO_LIVE_TESTS=1 (pass TEST_RUNNER_AUVIO_LIVE_TESTS=1 to xcodebuild).
@MainActor
final class LiveWiringTests: XCTestCase {
    override func setUp() async throws {
        try await super.setUp()
        let environment = ProcessInfo.processInfo.environment
        guard (environment["AUVIO_LIVE_TESTS"] ?? environment["BITCHORD_LIVE_TESTS"]) == "1" else {
            throw XCTSkip("set AUVIO_LIVE_TESTS=1 to talk to YouTube")
        }
    }

    /// A music video and three YouTube Music songs (the "Daft Punk" search's top song and two of
    /// its radio). All four must resolve to whole, playable streams through the app's catalog.
    func testTheAppsResolverYieldsAPlayableStreamForSongsAndVideos() async throws {
        let ceiling = PlaybackQualityCeiling(network: NetworkMonitor())
        let resolver = StreamResolver.standard(
            session: AuvioHTTP.session,
            configuration: AppModel.streamConfiguration(ceiling: ceiling),
            poTokens: WebViewPoTokenProvider(),
            auth: InnerTubeStreamAuth(client: InnerTubeClient(session: AuvioHTTP.session))
        )
        var failures: [String] = []
        for id in ["dQw4w9WgXcQ", "khnokW3Mw24", "4D7u5KF7SP8", "7bBjiHl6mIQ"] {
            do {
                let stream = try await resolver.resolve(id)
                print("LIVE \(id): \(stream.profileId) itag \(stream.itag)")
            } catch {
                print("LIVE \(id): FAILED \(error)")
                failures.append(id)
            }
        }
        XCTAssertEqual(failures, [], "no playable stream for \(failures)")
    }
}
