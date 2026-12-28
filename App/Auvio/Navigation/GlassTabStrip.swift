import AuvioCore
import SwiftUI

enum DockSlide {
    static func destination(at x: CGFloat, width: CGFloat, rtl: Bool) -> AppTab? {
        guard width.isFinite, width > 0, x.isFinite else { return nil }
        let tabs = AppTab.allCases
        let fraction = min(max(x, 0), width) / width
        let slot = min(tabs.count - 1, Int(fraction * CGFloat(tabs.count)))
        return tabs[rtl ? tabs.count - 1 - slot : slot]
    }
}

/// The highlight previews the tab under a sliding finger. Defer the actual
/// selection until release so a pass over Search never summons the keyboard.
struct GlassTabStrip: View {
    let tab: AppTab
    let compact: Bool
    let reduceBlur: Bool
    let select: (AppTab) -> Void

    @Environment(\.layoutDirection) private var direction
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var solid
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.auvioMaterialOnly) private var materialOnly
    @Namespace private var selection
    @GestureState private var slideX: CGFloat?
    @State private var width: CGFloat = 0
    var motion = AuvioMotion()

    private var preview: AppTab {
        guard let slideX else { return tab }
        return DockSlide.destination(at: slideX, width: width, rtl: direction == .rightToLeft) ?? tab
    }

    private func commit(_ item: AppTab) {
        if item != tab { Haptics.shared.play(.select) }
        select(item)
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { item in
                Button { commit(item) } label: {
                    label(item, focused: item == preview)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityIdentifier(item.accessibilityID)
                .accessibilityAddTraits(item == tab ? .isSelected : [])
            }
        }
        .contentShape(Capsule())
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
        .highPriorityGesture(sweep, including: voiceOver ? .subviews : .all)
        .overlay { reflection }
        .padding(4)
        .modifier(AuvioGlass(shape: Capsule(), reduceBlur: reduceBlur, tint: preview.lightSource, floatingCapsule: true))
        .animation(motion.selection, value: preview)
    }

    private var sweep: some Gesture {
        DragGesture(minimumDistance: 10)
            .updating($slideX) { value, state, _ in
                state = isHorizontal(value) ? value.location.x : nil
            }
            .onEnded { value in
                guard isHorizontal(value),
                      let item = DockSlide.destination(at: value.location.x, width: width,
                                                      rtl: direction == .rightToLeft),
                      item != tab else { return }
                commit(item)
            }
    }

    private func isHorizontal(_ value: DragGesture.Value) -> Bool {
        abs(value.translation.width) > abs(value.translation.height) && abs(value.translation.height) < 64
    }

    @ViewBuilder private var reflection: some View {
        if let slideX, width > 0, motion.enabled, !reduceBlur, !solid, contrast != .increased {
            Capsule()
                .strokeBorder(RadialGradient(colors: [.white.opacity(0.97), .clear],
                                             center: UnitPoint(x: min(1, max(0, slideX / width)), y: 0.1),
                                             startRadius: 1, endRadius: 78), lineWidth: 1.6)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    private func label(_ item: AppTab, focused: Bool) -> some View {
        VStack(spacing: 3) {
            Image(systemName: item.dockSymbol(selected: focused))
                .font(.system(size: 21, weight: focused ? .bold : .medium))
                .frame(height: 23)
                .scaleEffect(focused && slideX != nil && motion.enabled ? 1.09 : 1)
            if !compact {
                Text(item.title)
                    .font(.system(.caption2, design: .rounded, weight: focused ? .bold : .medium))
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
        }
        .foregroundStyle(Color.primary.opacity(focused || contrast == .increased ? 1 : 0.78))
        .frame(maxWidth: .infinity, minHeight: compact ? 44 : 48)
        .contentShape(Rectangle())
        .background { if focused { bubble(item) } }
    }

    @ViewBuilder private func bubble(_ item: AppTab) -> some View {
        if #available(iOS 26, *), !materialOnly, !reduceBlur, !solid, contrast != .increased, motion.enabled {
            Capsule().fill(.clear)
                .glassEffect(.regular.tint(item.lightSource.opacity(0.22)).interactive(), in: Capsule())
                .glassEffectID("selected", in: selection)
        } else {
            Capsule()
                .fill(LinearGradient(colors: [
                    .primary.opacity(contrast == .increased ? 0.30 : 0.19),
                    item.lightSource.opacity(0.25), .primary.opacity(0.10)
                ], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Capsule().strokeBorder(.white.opacity(0.33), lineWidth: 0.8))
                .matchedGeometryEffect(id: "selected", in: selection)
        }
    }
}
