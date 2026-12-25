import AuvioCore
import SwiftUI

// Ports ui/theme/Theme.kt. Android shipped SF Pro Display and hand-picked colours to look like
// Apple Music; on iOS the system font and semantic colours are that look already, so the palette
// only names the few values the app draws that iOS has no semantic colour for.

enum AppTheme {
    /// Apple Music's red, kept for the spots that want it whatever the theme (Replay's rank badge).
    static let accentRed = Color(red: 0xFA / 255, green: 0x2D / 255, blue: 0x48 / 255)

    /// The page gutter every shelf and row lines up on (Android's `PAGE_GUTTER`).
    static let gutter: CGFloat = 16
    /// Thumbnail corner shared by rows, the mini player and cards (Android's 8 dp).
    static let artCorner: CGFloat = 8
    /// The floating bars never run wider than this on an iPad or in landscape
    /// (Android's `FLOATING_BAR_MAX_WIDTH`).
    static let floatingBarMaxWidth: CGFloat = 600
    static let canvas = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? .black : UIColor(red: 245/255, green: 245/255, blue: 247/255, alpha: 1)
    })
    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 16/255, green: 16/255, blue: 20/255, alpha: 1) : .white
    })

    /// Heavy, tight typography — the backbone of the Apple Music look (Theme.kt's type scale).
    enum Typeface {
        static let display = Font.largeTitle.bold()
        static let headlineLarge = Font.title.bold()
        static let headline = Font.title2.bold()
        static let titleLarge = Font.title3.bold()
        static let title = Font.body.weight(.semibold)
        static let body = Font.body
        static let bodySmall = Font.subheadline
        static let label = Font.caption.weight(.semibold)
        static let labelSmall = Font.caption2.weight(.semibold)
    }
}

extension ThemeMode {
    /// The colour scheme to force on the window: nil follows the system (Android's
    /// `isSystemInDarkTheme()` under `ThemeMode.SYSTEM`).
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    /// The UIKit style the same choice maps onto, for windows SwiftUI doesn't own (the sign-in
    /// web view, share sheets).
    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// A single static path of offset record grooves, clipped by the card that owns it.
struct AuvioGrooves: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = max(rect.width, rect.height) * 0.58
        let center = CGPoint(x: rect.maxX - rect.width * 0.12, y: rect.minY + rect.height * 0.18)
        for index in 0..<9 {
            let r = radius * (0.36 + CGFloat(index) * 0.08)
            path.addEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
        }
        return path
    }
}

extension View {
    func auvioGrooves(_ color: Color) -> some View {
        overlay {
            AuvioGrooves().stroke(color, lineWidth: 1)
                .clipped().allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}
