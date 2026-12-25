import AuvioCore
import SwiftUI
import Perception

// Ports the shelf composables of ui/screens/HomeScreen.kt: SectionHeader, RecentShelf (with its
// list / grid toggle), HeroShelf + HeroCard, Shelf + ShelfCard. Explore's mood pages reuse
// HomeShelfRow and BrowseSectionHeader, as Android reuses Shelf and SectionHeader.

/// `SectionHeader`: a shelf's heading and strapline, both in the app's language where known.
struct BrowseSectionHeader: View {
    let title: String
    var subtitle: String = ""
    /// Only Recents carries a trailing control (its layout toggle).
    var trailing: AnyView?

    var body: some View {
        WithPerceptionTracking {

        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(ShelfLocalization.title(title))
                    .font(BrowseFont.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                let strapline = ShelfLocalization.subtitle(subtitle)
                if !strapline.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text(strapline)
                        .font(BrowseFont.title)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let trailing { trailing }
        }
        .padding(.horizontal, BrowseMetrics.gutter)
        .padding(.vertical, 10)

        }
    }
}

/// `Shelf`: a heading over a sideways row of square cards.
struct HomeShelfRow: View {
    let shelf: HomeShelf
    let onOpen: (ShelfItem) -> Void
    /// Nil where a card has nothing behind it to act on (Explore's mood pages).
    var onMenu: ((ShelfItem) -> Void)?

    var body: some View {
        WithPerceptionTracking {

        VStack(alignment: .leading, spacing: 0) {
            BrowseSectionHeader(title: shelf.title, subtitle: shelf.subtitle)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: BrowseMetrics.cardSpacing) {
                    ForEach(Array(shelf.items.enumerated()), id: \.offset) { index, item in
                        HomeShelfCard(item: item)
                            .cardGestures(item: item, onOpen: onOpen, onMenu: onMenu)
                            .prefetchingCovers(after: index, in: shelf.items, ahead: 6, pixels: ArtworkSize.card) { [$0.thumbnailUrl] }
                    }
                }
                .padding(.horizontal, BrowseMetrics.gutter)
            }
            .auvioScrollClipDisabled()
        }
        .padding(.bottom, BrowseMetrics.shelfBottom)

        }
    }
}

extension View {
    /// When this shelf appears, starts loading the first cards of the two shelves below it, so a
    /// shelf scrolled up into view has its covers (a sideways row's cards warm each other).
    func prefetchingShelfCovers(after index: Int, in shelves: [HomeShelf]) -> some View {
        prefetchingCovers(after: index, in: shelves, ahead: 2, pixels: ArtworkSize.card) {
            $0.items.prefix(6).map(\.thumbnailUrl)
        }
    }
}

/// `ShelfCard`: square artwork, one-line title, one-line subtitle.
struct HomeShelfCard: View {
    let item: ShelfItem

    var body: some View {
        WithPerceptionTracking {

        VStack(alignment: .leading, spacing: 0) {
            CroppedArtwork(raw: item.thumbnailUrl, pixels: ArtworkSize.card, width: BrowseMetrics.shelfCardWidth,
                           cornerRadius: item.shelfBrowseItem?.type == .artist ? BrowseMetrics.shelfCardWidth / 2 : 14)
                .overlay(alignment: .bottomTrailing) {
                    if item.shelfBrowseItem?.type == .playlist {
                        Image(systemName: "music.note.list")
                            .font(.caption.bold()).foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(.black.opacity(0.62), in: Circle())
                            .overlay(Circle().strokeBorder(.white.opacity(0.32)))
                            .padding(7).accessibilityHidden(true)
                    }
                }
            Text(item.title)
                .font(BrowseFont.title)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .padding(.top, 10)
            Text(ShelfLocalization.cardSubtitle(item.subtitle))
                .font(BrowseFont.body)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(width: BrowseMetrics.shelfCardWidth, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(Text(verbatim: item.title))
        .accessibilityValue(Text(verbatim: ShelfLocalization.cardSubtitle(item.subtitle)))
        .accessibilityIdentifier("shelfCard")

        }
    }
}

/// `HeroShelf`: the lead shelf's big cards, 70% of the page wide so the next one peeks in.
struct HeroShelf: View {
    let shelf: HomeShelf
    let width: CGFloat
    let onOpen: (ShelfItem) -> Void
    var onMenu: ((ShelfItem) -> Void)?

    var body: some View {
        WithPerceptionTracking {

        VStack(alignment: .leading, spacing: 0) {
            BrowseSectionHeader(title: shelf.title, subtitle: shelf.subtitle)
            HeroCardsRow(items: shelf.items, width: width, onOpen: onOpen, onMenu: onMenu)
        }
        .padding(.bottom, BrowseMetrics.shelfBottom)

        }
    }
}

private struct HeroCardsRow: View {
    let items: [ShelfItem]
    let width: CGFloat
    let onOpen: (ShelfItem) -> Void
    var onMenu: ((ShelfItem) -> Void)?
    @Environment(\.homeHeroHeightLimit) private var heightLimit

    var body: some View {
        WithPerceptionTracking {

        let cardSize = BrowseMetrics.heroCardSize(width, heightLimit: heightLimit)
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: BrowseMetrics.cardSpacing) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    HeroCard(item: item, size: cardSize)
                        .cardGestures(item: item, onOpen: onOpen, onMenu: onMenu)
                        .overlay(alignment: .topTrailing) {
                            if let onMenu, item.shelfBrowseItem?.type == .playlist {
                                Button { onMenu(item) } label: {
                                    Image(systemName: AppSymbol.more)
                                        .font(.headline).foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .modifier(AuvioGlass(shape: Circle(), interactive: true))
                                        .environment(\.colorScheme, .dark)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(L10n.more)
                                .accessibilityHint(item.title)
                                .accessibilityIdentifier("hero.playlistMenu")
                                .padding(10)
                            }
                        }
                        .prefetchingCovers(after: index, in: items, ahead: 2, pixels: ArtworkSize.header) { [$0.thumbnailUrl] }
                }
            }
            .padding(.horizontal, BrowseMetrics.gutter)
        }
        .auvioScrollClipDisabled()

        }
    }
}

/// `HeroCard`: artwork with the caption laid over a dark scrim, as on Apple Music's Listen Now.
struct HeroCard: View {
    let item: ShelfItem
    let size: CGSize
    private var width: CGFloat { size.width }

    var body: some View {
        WithPerceptionTracking {

        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        ArtworkPaletteReader(artwork: item.thumbnailUrl, artPixels: ArtworkSize.card) { palette in
            Color.clear
                .frame(width: width, height: size.height)
                .overlay {
                    if item.shelfBrowseItem?.type == .playlist {
                        // Float the original square sleeve above a matching vinyl edge.
                        // The title sits on the colour field instead of covering the art.
                        ZStack(alignment: .top) {
                            LinearGradient(colors: [palette.accentColor, palette.washColor, palette.backgroundColor],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                                .auvioGrooves(.white.opacity(0.18))
                            ZStack {
                                Circle().fill(.black.opacity(0.68))
                                    .overlay(Circle().strokeBorder(.white.opacity(0.22), lineWidth: 1))
                                    .overlay(Circle().inset(by: 6).stroke(.white.opacity(0.10)))
                                    .overlay(Circle().inset(by: 12).stroke(.white.opacity(0.10)))
                                    .offset(x: width * 0.14)
                                ArtworkImage(item.thumbnailUrl, pixels: ArtworkSize.card, cornerRadius: 14)
                                    .frame(width: width * 0.62, height: width * 0.62)
                                    .rotationEffect(.degrees(-5))
                                    .offset(x: -width * 0.07)
                                    .shadow(color: .black.opacity(0.24), radius: 8, y: 5)
                            }
                            .frame(width: width * 0.62, height: width * 0.62)
                            .padding(.top, min(width * 0.14, size.height * 0.09))
                        }
                    } else {
                        ArtworkImage(item.thumbnailUrl, pixels: ArtworkSize.header, cornerRadius: 0)
                    }
                }
                .overlay {
                    LinearGradient(stops: [
                        .init(color: .clear, location: 0.34),
                        .init(color: palette.washColor.opacity(0.54), location: 0.74),
                        .init(color: palette.washColor, location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                }
                .overlay {
                    LinearGradient(colors: [.clear, .black.opacity(0.86)],
                                   startPoint: UnitPoint(x: 0.5, y: 0.35), endPoint: .bottom)
                }
                .overlay(alignment: .bottomLeading) { caption }
                .clipShape(shape)
                .overlay(shape.strokeBorder(.white.opacity(0.16)))
                .contentShape(shape)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(Text(verbatim: item.title))
                .accessibilityValue(Text(verbatim: ShelfLocalization.cardSubtitle(item.subtitle)))
                .accessibilityIdentifier("heroCard")
        }
        }
    }

    private var caption: some View {
        HStack(alignment: .bottom, spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                Text(item.title).font(.title2.bold()).lineLimit(2)
                if !item.subtitle.isEmpty {
                    Text(ShelfLocalization.cardSubtitle(item.subtitle))
                        .font(.subheadline).lineLimit(2)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if item.shelfSong != nil || item.shelfBrowseItem != nil {
                Image(systemName: item.shelfSong != nil ? AppSymbol.play : "chevron.forward")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .modifier(AuvioGlass(shape: Circle()))
                    .environment(\.colorScheme, .dark)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(.white)
        .padding(16)
    }
}

/// `RecentShelf`: the listener's history, as four-track columns scrolling sideways (the artist
/// page's Top songs treatment) or as big cards; the heading's button flips between the two and
/// the choice is remembered.
struct RecentShelf: View {
    let shelf: HomeShelf
    let width: CGFloat
    let onOpen: (ShelfItem) -> Void
    var onMenu: ((ShelfItem) -> Void)?

    @RequiredEnvironment(\.auvioSettings) private var settings
    private static let tracksPerColumn = 4

    var body: some View {
        WithPerceptionTracking {

        let isList = settings.homeRecentsViewType == .list
        VStack(alignment: .leading, spacing: 0) {
            BrowseSectionHeader(title: shelf.title, subtitle: shelf.subtitle, trailing: AnyView(toggle(isList: isList)))
            if isList {
                let columnWidth = BrowseMetrics.trackColumnWidth(width)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 12) {
                        ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
                            VStack(spacing: 0) {
                                ForEach(Array(column.enumerated()), id: \.offset) { _, item in
                                    RecentTrackRow(item: item, onOpen: onOpen, onMenu: onMenu)
                                }
                            }
                            .frame(width: columnWidth, alignment: .top)
                        }
                    }
                    .padding(.horizontal, BrowseMetrics.gutter)
                }
                // A free-scrolling row, as HomeScreen.kt's plain LazyRow (no snapping).
                .auvioScrollClipDisabled()
            } else {
                HeroCardsRow(items: shelf.items, width: width, onOpen: onOpen, onMenu: onMenu)
            }
        }
        .padding(.bottom, BrowseMetrics.shelfBottom)

        }
    }

    private var columns: [[ShelfItem]] {
        stride(from: 0, to: shelf.items.count, by: Self.tracksPerColumn).map {
            Array(shelf.items[$0..<min($0 + Self.tracksPerColumn, shelf.items.count)])
        }
    }

    private func toggle(isList: Bool) -> some View {
        Button {
            Haptics.shared.play(.select)
            settings.homeRecentsViewType = isList ? .grid : .list
        } label: {
            Image(systemName: isList ? AppSymbol.gridView : AppSymbol.listView)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isList ? L10n.switchToGridView : L10n.switchToListView)
        .accessibilityIdentifier("home.recentsLayout")
    }
}

/// `RecentTrackRow`: a compact track row with a More button (the long-press menu).
private struct RecentTrackRow: View {
    let item: ShelfItem
    let onOpen: (ShelfItem) -> Void
    var onMenu: ((ShelfItem) -> Void)?

    var body: some View {
        WithPerceptionTracking {

        HStack(spacing: 12) {
            CroppedArtwork(raw: item.thumbnailUrl, pixels: ArtworkSize.row, width: 48, cornerRadius: 7)
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title)
                    .font(BrowseFont.title)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(item.subtitle)
                    .font(BrowseFont.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let onMenu {
                Button {
                    onMenu(item)
                } label: {
                    Image(systemName: AppSymbol.more)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.more)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture { onOpen(item) }
        .onLongPressGesture(minimumDuration: 0.4) { onMenu?(item) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onOpen(item) }
        .accessibilityActions {
            if let onMenu, item.hasCardMenu {
                Button(L10n.more) { onMenu(item) }
            }
        }
        .accessibilityIdentifier("recentTrack")

        }
    }
}

extension View {
    /// Tap opens a card; holding it (Android's `combinedClickable` long click) opens its menu.
    func cardGestures(item: ShelfItem, onOpen: @escaping (ShelfItem) -> Void, onMenu: ((ShelfItem) -> Void)?) -> some View {
        self
            .contentShape(Rectangle())
            .onTapGesture { onOpen(item) }
            .onLongPressGesture(minimumDuration: 0.4) { onMenu?(item) }
            .accessibilityAction { onOpen(item) }
            .accessibilityActions {
                // Only where holding the card opens something: not on a mood page's cards, and
                // not on an artist (MainActivity's onBrowseLongPress skips artists).
                if let onMenu, item.hasCardMenu {
                    Button(L10n.more) { onMenu(item) }
                }
            }
    }
}

extension ShelfItem {
    /// Whether holding the card opens a menu: a track's, or an album's / playlist's (never an
    /// artist's), as BrowseNavigator.openCardMenu decides.
    var hasCardMenu: Bool {
        if shelfSong != nil { return true }
        guard let page = shelfBrowseItem else { return false }
        return page.type != .artist
    }
}
