import SwiftUI
import WidgetKit

// Ports widget/MediaWidget.kt (MediaWidgetSquare, MediaWidgetWide) and widget/MediaWidgetPill.kt:
// the three entries Android's widget picker offers, in its order.

@main
struct BitChordWidgetBundle: WidgetBundle {
    var body: some Widget {
        NowPlayingSquareWidget()
        NowPlayingWideWidget()
        NowPlayingPillWidget()
    }
}

/// "Now playing 2×2".
struct NowPlayingSquareWidget: Widget {
    static let kind = "com.music.bitchord.widget.square"

    var body: some WidgetConfiguration {
        let configuration = StaticConfiguration(kind: Self.kind, provider: NowPlayingProvider()) { entry in
            CompactWidgetView(snapshot: entry.snapshot, art: entry.art)
        }
        if #available(iOS 17.0, *) {
            configuration
                .configurationDisplayName(SharedStrings.widgetSquareLabel)
                .description(SharedStrings.widgetSquareDescription)
                .supportedFamilies([.systemSmall])
                // Keep the controls flush with the cover on systems that support widget margins.
                .contentMarginsDisabled()
        } else {
            configuration
                .configurationDisplayName(SharedStrings.widgetSquareLabel)
                .description(SharedStrings.widgetSquareDescription)
                .supportedFamilies([.systemSmall])
        }
    }
}

/// "Now playing 4×2".
struct NowPlayingWideWidget: Widget {
    static let kind = "com.music.bitchord.widget.wide"

    var body: some WidgetConfiguration {
        let configuration = StaticConfiguration(kind: Self.kind, provider: NowPlayingProvider()) { entry in
            WideWidgetView(snapshot: entry.snapshot, art: entry.art)
        }
        if #available(iOS 17.0, *) {
            configuration
                .configurationDisplayName(SharedStrings.widgetWideLabel)
                .description(SharedStrings.widgetWideDescription)
                .supportedFamilies([.systemMedium])
                .contentMarginsDisabled()
        } else {
            configuration
                .configurationDisplayName(SharedStrings.widgetWideLabel)
                .description(SharedStrings.widgetWideDescription)
                .supportedFamilies([.systemMedium])
        }
    }
}

/// "Now playing 4×1". iOS has no one-row Home Screen size; the medium slot is the closest.
struct NowPlayingPillWidget: Widget {
    static let kind = "com.music.bitchord.widget.pill"

    var body: some WidgetConfiguration {
        let configuration = StaticConfiguration(kind: Self.kind, provider: NowPlayingProvider()) { entry in
            PillWidgetView(snapshot: entry.snapshot, art: entry.art)
        }
        if #available(iOS 17.0, *) {
            configuration
                .configurationDisplayName(SharedStrings.widgetPillLabel)
                .description(SharedStrings.widgetPillDescription)
                .supportedFamilies([.systemMedium])
                .contentMarginsDisabled()
        } else {
            configuration
                .configurationDisplayName(SharedStrings.widgetPillLabel)
                .description(SharedStrings.widgetPillDescription)
                .supportedFamilies([.systemMedium])
        }
    }
}
