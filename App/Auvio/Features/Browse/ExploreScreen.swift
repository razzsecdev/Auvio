import AuvioCore
import SwiftUI
import PlaybackQueue
import Perception

/// Explore (ports ui/screens/ExploreScreen.kt and its place on the Explore tab in MainActivity.kt).
///
/// The page title, then YouTube Music's Moods & Genres: each server-defined section as a heading
/// over a two-column grid of coloured tiles, a tilted cover tucked into each tile's corner. Tapping
/// a tile opens its playlists (``MoodGenreScreen``). Pull to refresh.
struct ExploreScreen: View {
    @RequiredEnvironment(\.auvioAppModel) private var model
    let feed: HomeFeedModel?
    @State private var explore: ExploreModel

    @MainActor init(feed: HomeFeedModel? = nil, explore: ExploreModel? = nil) {
        self.feed = feed
        _explore = State(initialValue: explore ?? ExploreModel())
    }

    var body: some View {
        WithPerceptionTracking {

        let state = explore.state
        let discovery = feed.flatMap { $0.isLoaded(for: model.accounts.listenerKey) ? $0.discovery : nil } ?? []
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(discovery.prefix(2), id: \.feedKey) { shelf in
                    recommendations(shelf)
                }
                switch state {
                case .loading:
                    ExploreSkeleton()
                case .error(let message):
                    BrowseMessage(message: message, actionTitle: L10n.retry) { reload() }
                case .success(let sections):
                    ForEach(sections, id: \.title) { section in
                        MoodGenreGrid(section: section) { model.router.open(.moodGenre($0)) }
                    }
                }
                ForEach(discovery.dropFirst(2), id: \.feedKey) { shelf in
                    recommendations(shelf)
                }
            }
            .auvioTabContent()
        }
        .background(AuvioCanvas(tab: .explore))
        .refreshable { await explore.refresh(model.repository) }
        #if DEBUG
        .auvioOnChange(of: explore.state.value?.first?.items.first) { _, first in
            if let first, BrowseDebugLaunch.take("moodGenre") != nil { model.router.open(.moodGenre(first)) }
        }
        #endif
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard !explore.hasLoaded else { return }
            reload()
        }
        // A container: without this the screen identifier lands on every child and hides theirs.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.explore")

        }
    }

    private func recommendations(_ shelf: HomeShelf) -> some View {
        HomeShelfRow(shelf: shelf, onOpen: { item in
            BrowseNavigator(app: model).openCard(item, source: QueueSource(title: shelf.title, type: .explore))
        }, onMenu: { item in
            BrowseNavigator(app: model).openCardMenu(item)
        })
    }

    private func reload() {
        let catalog = model.repository
        // Unstructured (Android's viewModelScope), so leaving the tab can't strand the skeleton.
        Task { await explore.load(catalog) }
    }
}

/// `MoodGenreGrid`: a section heading over its tiles, two to a row. Lazy, where Android's rows are
/// not: a section runs to forty-odd tiles, each with a cover to load, most of them off screen, and
/// built at once they cost a hitch as each section scrolled in. Same columns and spacing.
struct MoodGenreGrid: View {
    let section: MoodGenreSection
    let onOpen: (MoodGenre) -> Void

    private static let columns = [GridItem(.adaptive(minimum: 136, maximum: 252), spacing: 12)]

    var body: some View {
        WithPerceptionTracking {

        VStack(alignment: .leading, spacing: 0) {
            BrowseSectionHeader(title: section.title)
            LazyVGrid(columns: Self.columns, spacing: 12) {
                ForEach(section.items.indices, id: \.self) { index in
                    MoodGenreTile(item: section.items[index]) { onOpen(section.items[index]) }
                }
            }
            .padding(.horizontal, BrowseMetrics.gutter)
        }
        .padding(.bottom, 22)

        }
    }
}

/// `MoodGenreCard`: a tile in the category's colour, its name in the top corner and a cover
/// rotated 16° and pushed past the bottom corner like a cropped album sleeve.
struct MoodGenreTile: View {
    let item: MoodGenre
    let onTap: () -> Void


    var body: some View {
        WithPerceptionTracking {

        let color = MoodColor.color(for: item.title)
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    if let artwork = item.thumbnailUrl {
                        ArtworkImage(artwork, pixels: ArtworkSize.card, cornerRadius: 33)
                            .frame(width: 66, height: 66)
                            .overlay(Circle().strokeBorder(.white.opacity(0.33)))
                            .background(Circle().fill(.black.opacity(0.20)).padding(-5))
                    } else {
                        Image(systemName: "waveform").font(.title2.weight(.medium))
                            .frame(width: 66, height: 66)
                            .background(.white.opacity(0.15), in: Circle())
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.up.forward")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 26, height: 26)
                        .background(.white.opacity(0.15), in: Circle())
                }
                .accessibilityHidden(true)
                Spacer(minLength: 16)
                Text(item.title)
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(.white)
            .padding(15)
            .frame(maxWidth: .infinity, minHeight: 142, alignment: .bottomLeading)
            .background {
                LinearGradient(colors: [color, color.darkened(0.60)],
                               startPoint: .topTrailing, endPoint: .bottomLeading)
                    .auvioRibbon(.white.opacity(0.20))
                    .overlay(LinearGradient(colors: [.black.opacity(0.06), .black.opacity(0.55)],
                                            startPoint: .top, endPoint: .bottom))
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(.white.opacity(0.25)))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityIdentifier("moodGenreTile")

        }
    }
}

/// `moodColor`: one of eight colours, picked by the title's Java `hashCode` so a category keeps the
/// colour it has on Android.
enum MoodColor {
    static let palette: [UInt32] = [0xE64A19, 0xEC0B65, 0x8664AC, 0x6B4EFF, 0xBE6100, 0x233C78, 0x4D97E5, 0xAA267E]

    static func index(for title: String) -> Int {
        Int((javaHashCode(title) & Int32.max) % 8)
    }

    static func color(for title: String) -> Color {
        let rgb = palette[index(for: title)]
        return Color(red: Double((rgb >> 16) & 0xFF) / 255, green: Double((rgb >> 8) & 0xFF) / 255, blue: Double(rgb & 0xFF) / 255)
    }

    /// `String.hashCode()`: s[0]·31^(n-1) + … + s[n-1] over UTF-16 units, wrapping at 32 bits.
    static func javaHashCode(_ text: String) -> Int32 {
        text.utf16.reduce(Int32(0)) { hash, unit in hash &* 31 &+ Int32(unit) }
    }
}

private extension Color {
    /// The colour with each channel scaled by `factor` (the tile gradient's darker end).
    func darkened(_ factor: Double) -> Color {
        let ui = UIColor(self)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        ui.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return Color(red: red * factor, green: green * factor, blue: blue * factor, opacity: alpha)
    }
}

/// `ExploreSkeleton`: five rows of two placeholder tiles.
private struct ExploreSkeleton: View {
    var body: some View {
        WithPerceptionTracking {

        VStack(spacing: 12) {
            ForEach(0..<5, id: \.self) { _ in
                HStack(spacing: 12) {
                    ForEach(0..<2, id: \.self) { _ in
                        ShimmerBlock(cornerRadius: 8)
                            .frame(maxWidth: .infinity)
                            .frame(height: 100)
                    }
                }
            }
        }
        .padding(.horizontal, BrowseMetrics.gutter)
        .padding(.top, 10)
        .accessibilityHidden(true)

        }
    }
}
