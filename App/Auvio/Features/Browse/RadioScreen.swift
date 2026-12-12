import AuvioCore
import InnerTube
import PlaybackQueue
import Perception
import SwiftUI

/// Preserve the priority of the current track, recommendations and queue.
/// Local files are never valid seeds, including legacy rows with a URI as their ID.
enum RadioSeeds {
    static func playable(_ tracks: [Song], limit: Int = 16) -> [Song] {
        var seen = Set<String>()
        var result: [Song] = []
        for song in tracks {
            guard result.count < limit else { break }
            let id = song.videoId.trimmingCharacters(in: .whitespacesAndNewlines)
            guard song.localUri == nil, !id.isEmpty, !id.contains("://"),
                  seen.insert(id).inserted else { continue }
            result.append(song)
        }
        return result
    }
}

struct RadioScreen: View {
    let feed: HomeFeedModel
    @RequiredEnvironment(\.auvioAppModel) private var app
    @RequiredEnvironment(\.auvioPlayer) private var player
    @State private var loadingID: String?
    @State private var moods: [MoodGenreSection] = []
    @State private var error = false
    @State private var recent: [Song] = []
    @State private var listener: String?
    var motion = AuvioMotion()
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        WithPerceptionTracking {
            let seeds = suggestions
            let stations = listener == app.accounts.listenerKey ? recent : []
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if let feature = seeds.first {
                        station(feature)
                            .padding(.horizontal, AppTheme.gutter)
                            .padding(.bottom, 20)
                    } else {
                        Button {
                            app.router.select(.search)
                        } label: {
                            Label("Choose a song for Radio", systemImage: AppSymbol.search)
                                .font(.headline).frame(maxWidth: .infinity, minHeight: 56)
                                .modifier(AuvioGlass(shape: Capsule(), interactive: true))
                        }
                        .buttonStyle(.plain)
                        .padding(AppTheme.gutter)
                    }
                    if !stations.isEmpty {
                        stationShelf("Recent stations", songs: stations)
                    }
                    if seeds.count > 1 {
                        stationShelf("Start a station", songs: Array(seeds.dropFirst()))
                    }
                    if error {
                        BrowseMessage(message: L10n.couldntLoadTracks, actionTitle: L10n.retry) {
                            Task { await loadMoods() }
                        }
                    }
                    ForEach(moods, id: \.title) { section in
                        MoodGenreGrid(section: section) { app.router.open(.moodGenre($0)) }
                    }
                }
                .padding(.bottom, 20)
            }
            .background(AppTheme.canvas)
            .navigationTitle("Radio")
            .task(id: app.accounts.listenerKey) {
                listener = app.accounts.listenerKey
                recent = readHistory()
                await loadMoods()
            }
            .refreshable { await loadMoods() }
            .accessibilityIdentifier("screen.radio")
        }
    }

    private var suggestions: [Song] {
        var tracks = [player.currentSong].compactMap { $0 }
        if feed.isLoaded(for: app.accounts.listenerKey), let shelves = feed.state.value {
            for shelf in shelves {
                tracks.append(contentsOf: shelf.items.compactMap(\.shelfSong))
                if tracks.count >= 30 { break }
            }
        }
        tracks.append(contentsOf: player.songs.prefix(16))
        if listener == app.accounts.listenerKey { tracks.append(contentsOf: recent) }
        return RadioSeeds.playable(tracks)
    }

    private func station(_ song: Song) -> some View {
        Button { start(song) } label: {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
                : AnyLayout(HStackLayout(spacing: 18))
            layout {
                ArtworkImage(song: song, pixels: ArtworkSize.card, cornerRadius: 16)
                    .frame(width: 104, height: 104)
                    .rotationEffect(.degrees(-5))
                VStack(alignment: .leading, spacing: 6) {
                    Image("AuvioMark").resizable().scaledToFit().frame(width: 34, height: 34)
                        .scaleEffect(loadingID == song.videoId && motion.enabled ? 0.82 : 1)
                        .animation(motion.selection, value: loadingID)
                        .accessibilityHidden(true)
                    Text(song.title).font(.title2.bold()).lineLimit(2)
                    Text(song.artist).font(.subheadline).lineLimit(2)
                    Label(L10n.startRadio, systemImage: AppSymbol.radio)
                        .font(.subheadline.bold())
                        .padding(.horizontal, 12).frame(minHeight: 44)
                        .modifier(AuvioGlass(shape: Capsule(), interactive: true))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(.white)
            .multilineTextAlignment(.leading)
            .padding(20)
            .background {
                ArtworkPaletteReader(artwork: song.thumbnailUrl) { palette in
                    LinearGradient(colors: [palette.accentColor, palette.backgroundColor],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                        .overlay(.black.opacity(0.47))
                }
            }
            .environment(\.colorScheme, .dark)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(alignment: .topTrailing) {
                if loadingID == song.videoId { ProgressView().tint(.white).padding() }
            }
        }
        .buttonStyle(.plain)
        .disabled(loadingID != nil)
        .animation(motion.selection, value: song.videoId)
    }

    private func stationShelf(_ title: String, songs: [Song]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            BrowseSectionHeader(title: title)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 16) {
                    ForEach(songs, id: \.videoId) { song in
                        Button { start(song) } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                ArtworkImage(song: song, pixels: ArtworkSize.card, cornerRadius: 14)
                                    .frame(width: 150, height: 150)
                                    .overlay(alignment: .bottomTrailing) {
                                        WithPerceptionTracking {
                                            if loadingID == song.videoId {
                                                ProgressView().tint(.white).padding()
                                            } else {
                                                Image(systemName: AppSymbol.radio)
                                                    .frame(width: 44, height: 44)
                                                    .modifier(AuvioGlass(shape: Circle()))
                                                    .padding(6)
                                            }
                                        }
                                    }
                                Text(song.title).font(.headline).lineLimit(1)
                                Text(song.artist).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                            }
                            .frame(width: 150, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(L10n.startRadio)
                    }
                }
                .padding(.horizontal, AppTheme.gutter)
            }
            .disabled(loadingID != nil)
        }
        .padding(.bottom, 22)
    }

    private func loadMoods() async {
        do {
            let sections = try await app.repository.moodAndGenres()
            guard !Task.isCancelled else { return }
            moods = sections
            error = false
        } catch {
            if !Task.isCancelled { self.error = moods.isEmpty }
        }
    }

    private var historyKey: String { "radio.seeds." + (listener ?? "guest") }

    private func readHistory() -> [Song] {
        guard let data = UserDefaults.standard.data(forKey: historyKey) else { return [] }
        return (try? JSONDecoder().decode([Song].self, from: data)) ?? []
    }

    private func start(_ song: Song) {
        guard loadingID == nil else { return }
        loadingID = song.videoId
        Haptics.shared.play(.resume)
        let account = app.accounts.listenerKey
        Task {
            defer { loadingID = nil }
            let result = await player.startRadio(from: song)
            guard account == listener, account == app.accounts.listenerKey else { return }
            if case .started = result {
                let seed = Song(videoId: song.videoId, title: song.title, artist: song.artist, thumbnailUrl: song.thumbnailUrl)
                recent = RadioSeeds.playable([seed] + readHistory(), limit: 12)
                if let data = try? JSONEncoder().encode(recent) {
                    UserDefaults.standard.set(data, forKey: historyKey)
                }
            } else if case .unavailable = result {
                player.notice = QueueNotice(message: L10n.couldntLoadTracks, symbol: AppSymbol.error)
            }
        }
    }
}
