import AuvioCore
import SwiftUI
import Perception

// The rows of ui/screens/SearchScreen.kt: SearchFilterTabs, SuggestionRow, TypeaheadSongRow,
// BrowseRow, RecentSearchEntityRow and TopResultCard. (Song hits use the shared SongRow.)

/// `SearchFilterTabs`: squarish pills scrolling sideways, the selected one inverted.
struct SearchFilterPills: View {
    let filter: SearchFilter
    let onChange: (SearchFilter) -> Void

    var body: some View {
        WithPerceptionTracking {

        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SearchFilter.allCases) { entry in
                    let selected = entry == filter
                    Button {
                        // Re-tapping the current filter changes nothing, so it doesn't buzz.
                        if !selected { Haptics.shared.play(.select) }
                        onChange(entry)
                    } label: {
                        Text(BrowseStrings.filterLabel(entry))
                            .font(BrowseFont.label)
                            .lineLimit(1)
                            .foregroundStyle(selected ? Color(.systemBackground) : Color.primary)
                            .padding(.horizontal, 15)
                            .frame(minHeight: 36)
                            .background(selected ? Color.primary : AppTheme.surface.opacity(0.68), in: Capsule())
                            .overlay(Capsule().strokeBorder(selected ? Color.clear : AppTab.search.lightSource.opacity(0.38), lineWidth: 0.8))
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                    .accessibilityIdentifier("search.filter.\(entry.rawValue)")
                }
            }
            .padding(.horizontal, BrowseMetrics.gutter)
            .padding(.vertical, 6)
        }

        }
    }
}

/// `SuggestionRow`: tap the text to search it, or the arrow to put it in the field and keep typing.
struct SuggestionRow: View {
    let term: String
    let onSearch: () -> Void
    let onFill: () -> Void

    var body: some View {
        WithPerceptionTracking {

        HStack(spacing: 16) {
            Image(systemName: AppSymbol.search)
                .font(.system(size: 18))
                .foregroundStyle(.secondary)
                .frame(width: 22)
            Text(term)
                .font(BrowseFont.title)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onFill) {
                // The arrow points up and back toward the field, mirrored in right-to-left.
                Image(systemName: "arrow.up.left")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .flipsForRightToLeftLayoutDirection(true)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.recentSearchEdit(term))
        }
        .padding(.leading, BrowseMetrics.gutter)
        .padding(.trailing, 8)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture(perform: onSearch)
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: Text(L10n.search), onSearch)
        .accessibilityIdentifier("search.suggestion")

        }
    }
}

/// `TypeaheadSongRow`: a live hit under the completions. Tap plays; holding opens the song menu.
struct TypeaheadSongRow: View {
    let song: Song
    let onTap: () -> Void
    let onMenu: () -> Void

    var body: some View {
        WithPerceptionTracking {

        HStack(spacing: 12) {
            CroppedArtwork(raw: song.thumbnailUrl, pixels: ArtworkSize.row, width: 48)
            VStack(alignment: .leading, spacing: 2) {
                ExplicitSongTitle(song: song, font: BrowseFont.title)
                Text(song.artist)
                    .font(BrowseFont.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, BrowseMetrics.gutter)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .onLongPressGesture(minimumDuration: 0.4) {
            Haptics.shared.play(.tap)
            onMenu()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: Text(L10n.more), onMenu)
        .accessibilityIdentifier("songRow")

        }
    }
}

/// `BrowseRow`: an album, playlist or artist (artists round).
struct BrowseResultRow: View {
    let item: BrowseItem
    let onTap: () -> Void
    let onMenu: (() -> Void)?

    var body: some View {
        WithPerceptionTracking {

        let isArtist = item.type == .artist
        HStack(spacing: 12) {
            CroppedArtwork(raw: item.thumbnailUrl, pixels: ArtworkSize.row, width: 48, cornerRadius: isArtist ? 24 : AppTheme.artCorner,
                           placeholderSymbol: isArtist ? AppSymbol.artist : AppSymbol.album)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(BrowseFont.title)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(item.subtitle.trimmingCharacters(in: .whitespaces).isEmpty ? Self.typeLabel(item.type) : item.subtitle)
                    .font(BrowseFont.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, BrowseMetrics.gutter)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .onLongPressGesture(minimumDuration: 0.4) {
            guard let onMenu else { return }
            Haptics.shared.play(.tap)
            onMenu()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("browseRow")

        }
    }

    /// The type as a word, for a row YouTube sent without a subtitle.
    static func typeLabel(_ type: BrowseType) -> String {
        switch type {
        case .album: return L10n.album
        case .artist: return L10n.artist
        case .playlist: return L10n.playlist
        case .other: return BrowseStrings.sectionMore
        }
    }
}

/// `RecentSearchEntityRow`: what was tapped before, with a button to forget it.
struct RecentSearchRow: View {
    let entity: SearchHistoryEntity
    let onTap: () -> Void
    let onRemove: () -> Void

    var body: some View {
        WithPerceptionTracking {

        HStack(spacing: 12) {
            CroppedArtwork(raw: entity.artworkUrl, pixels: ArtworkSize.row, width: 48,
                           cornerRadius: entity.entityType == .artist ? 24 : 15,
                           placeholderSymbol: entity.entityType == .artist ? AppSymbol.artist : AppSymbol.musicNote)
            VStack(alignment: .leading, spacing: 2) {
                Text(entity.title)
                    .font(BrowseFont.title)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(entity.subtitle.trimmingCharacters(in: .whitespaces).isEmpty ? Self.typeLabel(entity.entityType) : entity.subtitle)
                    .font(BrowseFont.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onRemove) {
                Image(systemName: AppSymbol.close)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(.primary.opacity(0.08), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.recentSearchRemove(entity.title))
            .accessibilityIdentifier("search.recent.remove")
        }
        .padding(.leading, 7)
        .padding(.trailing, 4)
        .padding(.vertical, 7)
        .auvioTile(radius: 22, tint: AppTab.search.lightSource)
        .padding(.horizontal, BrowseMetrics.gutter)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("search.recent")

        }
    }

    static func typeLabel(_ type: SearchHistoryEntity.EntityType) -> String {
        switch type {
        case .track: return L10n.shelfSongItem
        case .album: return L10n.album
        case .artist: return L10n.artist
        case .playlist: return L10n.playlist
        }
    }
}

/// `TopResultCard`: the unfiltered search's promoted hit, with Play and Playlist.
struct TopResultCard: View {
    let song: Song
    let onPlay: () -> Void
    let onPlaylist: () -> Void
    let onMenu: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        WithPerceptionTracking {

        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        let actions = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 10))
        VStack(alignment: .leading, spacing: 0) {
            Label(BrowseStrings.topResult, systemImage: "sparkles")
                .font(.caption.bold())
                .textCase(.uppercase).tracking(1.4)
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 14) {
                if !typeSize.isAccessibilitySize {
                    CroppedArtwork(raw: song.thumbnailUrl, pixels: ArtworkSize.card, width: 84, cornerRadius: 21)
                        .overlay(RoundedRectangle(cornerRadius: 21, style: .continuous).strokeBorder(.white.opacity(0.36)))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(song.title)
                        .font(BrowseFont.titleLarge)
                        .foregroundStyle(.primary)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    Text(song.artist)
                        .font(BrowseFont.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                Button(action: onMenu) {
                    Image(systemName: AppSymbol.more)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 40, height: 40)
                        .background(.primary.opacity(0.09), in: Circle())
                        .frame(width: 48, height: 48)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.more)
            }
            .padding(.top, 10)
            actions {
                Button(action: onPlay) {
                    Label(L10n.play, systemImage: AppSymbol.play)
                }
                .buttonStyle(ResultActionStyle(prominent: true))
                .accessibilityIdentifier("search.topResult.play")
                Button(action: onPlaylist) {
                    Label(L10n.playlistAction, systemImage: AppSymbol.playlistAdd)
                }
                .buttonStyle(ResultActionStyle(prominent: false))
                .accessibilityIdentifier("search.topResult.playlist")
            }
            .padding(.top, 12)
        }
        .padding(16)
        .background {
            ArtworkPaletteReader(artwork: song.thumbnailUrl, artPixels: ArtworkSize.row) { palette in
                LinearGradient(colors: [palette.accentColor.opacity(0.33), AppTab.search.lightSource.opacity(0.10)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .background(AppTheme.surface)
                    .auvioRibbon(.primary.opacity(0.07))
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(0.32)))
        .contentShape(shape)
        .onTapGesture(perform: onPlay)
        .onLongPressGesture(minimumDuration: 0.4) {
            Haptics.shared.play(.tap)
            onMenu()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("search.topResult")
        .padding(.horizontal, BrowseMetrics.gutter)
        .padding(.vertical, 8)

        }
    }
}

/// Material's `OutlinedButton`: a capsule outline around icon and label. iOS has no outlined
/// button style of its own; this is the nearest drawing of it.
private struct ResultActionStyle: ButtonStyle {
    let prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(prominent ? Color(.systemBackground) : Color.primary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(prominent ? Color.primary : Color.primary.opacity(0.09), in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.68 : 1)
    }
}
