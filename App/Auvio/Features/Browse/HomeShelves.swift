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
            CroppedArtwork(raw: item.thumbnailUrl, pixels: ArtworkSize.card, width: BrowseMetrics.shelfCardWidth - 12,
                           cornerRadius: item.shelfBrowseItem?.type == .artist ? BrowseMetrics.shelfCardWidth / 2 : 16)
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
                .padding(.top, 9)
                    .padding(.horizontal, 5)
            Text(ShelfLocalization.cardSubtitle(item.subtitle))
                .font(BrowseFont.body)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                    .padding(.horizontal, 5)
                    .padding(.bottom, 5)
        }
        .padding(6)
        .frame(width: BrowseMetrics.shelfCardWidth, alignment: .leading)
        .auvioTile(radius: 22, tint: AppTab.home.lightSource)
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

        let shape = RoundedRectangle(cornerRadius: 30, style: .continuous)
        ArtworkPaletteReader(artwork: item.thumbnailUrl, artPixels: ArtworkSize.card) { palette in
            Color.clear
                .frame(width: width, height: size.height)
                .overlay {
                    ArtworkImage(item.thumbnailUrl, pixels: ArtworkSize.header, cornerRadius: 0)
                }
                .overlay {
                    LinearGradient(stops: [
                        .init(color: .clear, location: 0.42),
                        .init(color: palette.washColor.opacity(0.28), location: 0.70),
                        .init(color: palette.backgroundColor, location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                }
                .overlay(alignment: .topLeading) {
                    if item.shelfBrowseItem?.type == .playlist {
                        Image(systemName: "music.note.list")
                            .font(.headline).foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(.black.opacity(0.48), in: Circle())
                            .overlay(Circle().strokeBorder(.white.opacity(0.41)))
                            .padding(14).accessibilityHidden(true)
                    }
                }
                .overlay(alignment: .bottomLeading) { caption }
                .clipShape(shape)
                .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.46), .clear, .white.opacity(0.23)],
                                                            startPoint: .topLeading, endPoint: .bottomTrailing)))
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
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                Text(item.title).font(.system(.title2, design: .rounded, weight: .bold)).lineLimit(2)
                if !item.subtitle.isEmpty {
                    Text(ShelfLocalization.cardSubtitle(item.subtitle))
                        .font(.subheadline).lineLimit(1)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if item.shelfSong != nil || item.shelfBrowseItem != nil {
                Image(systemName: item.shelfSong != nil ? AppSymbol.play : "chevron.forward")
                    .font(.headline.bold()).foregroundStyle(.black)
                        .frame(width: 40, height: 40)
                        .background(.white, in: Circle())
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(.white)
        .padding(.leading, 15)
        .padding(.trailing, 10)
        .padding(.vertical, 12)
        .modifier(AuvioGlass(shape: RoundedRectangle(cornerRadius: 22, style: .continuous)))
        .environment(\.colorScheme, .dark)
        .padding(9)
    }
}

/// Pairs of recently played items. Use whole columns at each viewport
/// width so the first screenful is always tappable, even in Split View.
struct RecentGrid: View {
    let items: [ShelfItem]
    let width: CGFloat
    let onOpen: (ShelfItem) -> Void
    var onMenu: ((ShelfItem) -> Void)?
    @Environment(\.dynamicTypeSize) private var typeSize

    static func tileWidth(in width: CGFloat, largeText: Bool) -> CGFloat {
        let span = max(0, width - 2 * BrowseMetrics.gutter)
        let slots = largeText ? 1 : max(1, min(4, Int((span + 10) / 160)))
        return (span - CGFloat(slots - 1) * 10) / CGFloat(slots)
    }

    var body: some View {
        let tileWidth = Self.tileWidth(in: width, largeText: typeSize >= .xxLarge)
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: 10) {
                ForEach(Array(stride(from: 0, to: items.count, by: 2)), id: \.self) { start in
                    VStack(spacing: 10) {
                        ForEach(start..<min(start + 2, items.count), id: \.self) { index in
                            tile(items[index], width: tileWidth)
                        }
                    }
                }
            }
            .padding(.horizontal, BrowseMetrics.gutter)
        }
        .auvioScrollClipDisabled()
    }

    private func tile(_ item: ShelfItem, width: CGFloat) -> some View {
        let playlist = item.shelfBrowseItem?.type == .playlist && onMenu != nil
        return HStack(spacing: 0) {
            HStack(spacing: 9) {
                CroppedArtwork(raw: item.thumbnailUrl, pixels: ArtworkSize.row, width: 44, cornerRadius: 13)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .lineLimit(typeSize.isAccessibilitySize ? 3 : 2)
                        .foregroundStyle(.primary)
                    if width >= 220 && !item.subtitle.isEmpty {
                        Text(ShelfLocalization.cardSubtitle(item.subtitle))
                            .font(.caption).lineLimit(1).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, 6)
            .padding(.trailing, playlist ? 0 : 8)
            .frame(minHeight: 58)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(Text(verbatim: item.title))
            .accessibilityValue(Text(verbatim: ShelfLocalization.cardSubtitle(item.subtitle)))
            .cardGestures(item: item, onOpen: onOpen, onMenu: onMenu)
            if playlist, let onMenu {
                Button { onMenu(item) } label: {
                    Image(systemName: AppSymbol.more)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.more)
            }
        }
        .frame(width: width)
        .auvioTile(radius: 19, tint: AppTab.home.lightSource)
    }
}

/// History switches between detailed four-track columns and quick-access tiles.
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
                RecentGrid(items: shelf.items, width: width, onOpen: onOpen, onMenu: onMenu)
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
            CroppedArtwork(raw: item.thumbnailUrl, pixels: ArtworkSize.row, width: 48, cornerRadius: 13)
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
        .padding(6)
        .auvioTile(radius: 19, tint: AppTab.home.lightSource)
        .padding(.vertical, 3)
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
