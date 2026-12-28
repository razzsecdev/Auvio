import SwiftUI

// Each destination has its own pair of light sources. The canvas stays fixed
// behind the scroll view. Only the floating controls sample what crosses them.
extension AppTab {
    var lightSource: Color {
        switch self {
        case .home: return Color(red: 0.61, green: 0.39, blue: 1)
        case .explore: return Color(red: 0.03, green: 0.71, blue: 0.79)
        case .radio: return Color(red: 1, green: 0.32, blue: 0.19)
        case .library: return Color(red: 0.23, green: 0.47, blue: 1)
        case .search: return Color(red: 0.08, green: 0.78, blue: 0.60)
        }
    }

    var reflectedLight: Color {
        switch self {
        case .home: return .pink
        case .explore: return .indigo
        case .radio: return .purple
        case .library: return .cyan
        case .search: return .blue
        }
    }

    func dockSymbol(selected: Bool) -> String {
        switch self {
        case .home: return selected ? "house.fill" : "house"
        case .explore: return selected ? "square.grid.2x2.fill" : "square.grid.2x2"
        case .radio: return "dot.radiowaves.left.and.right"
        case .library: return selected ? "books.vertical.fill" : "books.vertical"
        case .search: return "magnifyingglass"
        }
    }
}

struct AuvioCanvas: View {
    let tab: AppTab
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduce
    @AppStorage("appearance.energySaver") private var saver = false

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            AppTheme.canvas
            if contrast != .increased && !reduce && !saver {
                GeometryReader { proxy in
                    let span = min(720, max(proxy.size.width, 300))
                    RadialGradient(colors: [tab.lightSource.opacity(dark ? 0.40 : 0.26), .clear],
                                   center: UnitPoint(x: 0.04, y: 0), startRadius: 0, endRadius: span * 0.96)
                    RadialGradient(colors: [tab.reflectedLight.opacity(dark ? 0.26 : 0.17), .clear],
                                   center: UnitPoint(x: 1, y: 0.16), startRadius: 0, endRadius: span * 0.74)
                    RadialGradient(colors: [tab.lightSource.opacity(dark ? 0.15 : 0.10), .clear],
                                   center: .bottom, startRadius: 0, endRadius: span * 0.65)
                }
                ArtworkLight(tab: tab)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

// Printed on the cards, not a playback visualizer. A single static path keeps
// scrolling independent of the playback clock on older phones.
struct AuvioRibbon: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
        }
        for index in 0...10 {
            let f = CGFloat(index) / 10
            path.move(to: point(-0.1, 0.32 + f * 0.46))
            path.addCurve(to: point(0.54, 0.5 - f * 0.18),
                          control1: point(0.17, -0.20 + f * 0.98),
                          control2: point(0.27, 1.28 - f * 0.5))
            path.addCurve(to: point(1.12, 0.13 + f * 0.67),
                          control1: point(0.79, -0.22 - f * 0.18),
                          control2: point(0.85, 0.84 + f * 0.46))
        }
        return path
    }
}

extension View {
    func auvioRibbon(_ color: Color) -> some View {
        overlay {
            AuvioRibbon().stroke(color, lineWidth: 0.85)
                .clipped().allowsHitTesting(false).accessibilityHidden(true)
        }
    }

    // Scrolling rows use a single pass of colour, with the same edge light
    // as the live glass. No blur view is allocated for each result.
    func auvioTile(radius: CGFloat = 20, tint: Color = .clear) -> some View {
        modifier(AuvioTile(radius: radius, tint: tint))
    }
}

private struct AuvioTile: ViewModifier {
    let radius: CGFloat
    let tint: Color
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var solid
    @AppStorage("appearance.liquidGlass") private var glass = true

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let dark = scheme == .dark
        let clear = glass && !solid && contrast != .increased
        content
            .background {
                if clear {
                    shape.fill(LinearGradient(colors: [.white.opacity(dark ? 0.115 : 0.87),
                                                       .white.opacity(dark ? 0.045 : 0.48)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(shape.fill(tint.opacity(dark ? 0.09 : 0.05)))
                } else {
                    shape.fill(AppTheme.surface)
                }
            }
            .overlay {
                shape.strokeBorder(LinearGradient(colors: [.white.opacity(dark ? 0.30 : 0.96),
                                                            .primary.opacity(0.05), .primary.opacity(0.13)],
                                                  startPoint: .topLeading, endPoint: .bottomTrailing),
                                   lineWidth: contrast == .increased ? 1.5 : 0.8)
                    .allowsHitTesting(false)
            }
    }
}

struct AuvioPageTitle: View {
    let tab: AppTab
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: tab.dockSymbol(selected: true))
                .font(.system(size: 15, weight: .bold))
                .frame(width: 30, height: 30)
                .background(tab.lightSource.opacity(0.20), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.36)))
                .accessibilityHidden(true)
            Text(tab.title)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .lineLimit(1).minimumScaleFactor(0.65)
                .accessibilityAddTraits(.isHeader)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

struct AuvioDial: View {
    var body: some View {
        ZStack {
            Circle().fill(.black.opacity(0.28))
            Circle().strokeBorder(.white.opacity(0.36), lineWidth: 0.75)
            Circle().inset(by: 7).stroke(.white.opacity(0.70),
                                         style: StrokeStyle(lineWidth: 6, dash: [1, 5]))
            Circle().trim(from: 0.57, to: 0.84)
                .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}
