import AuvioCore
import Combine
import Perception
import SwiftUI

/// One pair of soft reflections for the visible root. Only the playing state
/// and artwork URL matter here. The playhead never drives SwiftUI layout.
struct ArtworkLight: View {
    let tab: AppTab
    @Environment(\.auvioPlayer) private var player
    @Environment(\.auvioAppRouter) private var router
    @Environment(\.auvioSettings) private var settings
    @Environment(\.scenePhase) private var phase
    @Environment(\.colorScheme) private var scheme
    @AppStorage("appearance.liquidGlass") private var glass = true
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    var motion = AuvioMotion()

    var body: some View {
        WithPerceptionTracking {
            if glass, let router, router.selectedTab == tab, router.path(for: tab).isEmpty,
               router.sheet == nil, !router.nowPlaying.isPresented,
               settings?.reduceDynamicBlur == false, let player,
               let cover = player.currentSong?.thumbnailUrl, !cover.isEmpty {
                let animate = motion.enabled && !lowPower && phase == .active && player.isPlaying
                ArtworkPaletteReader(artwork: cover, artPixels: ArtworkSize.row) { palette in
                    Reflections(accent: palette.accentColor, wash: palette.washColor, moving: animate)
                        .opacity(scheme == .dark ? 0.41 : 0.26)
                }
                .onAppear { lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
                .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                    lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                }
            }
        }
    }
}

/// Offset cached gradient layers with Core Animation. Pausing playback freezes
/// them at their presentation positions instead of snapping back to the start.
private struct Reflections: UIViewRepresentable {
    let accent: Color
    let wash: Color
    let moving: Bool

    func makeUIView(context: Context) -> Field { Field(frame: .zero) }

    func updateUIView(_ field: Field, context: Context) {
        field.apply(accent: UIColor(accent), wash: UIColor(wash), moving: moving)
    }

    final class Field: UIView {
        private let leading = CAGradientLayer()
        private let trailing = CAGradientLayer()
        private var moving = false

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            clipsToBounds = true
            for glow in [leading, trailing] {
                glow.type = .radial
                glow.startPoint = CGPoint(x: 0.5, y: 0.5)
                glow.endPoint = CGPoint(x: 1, y: 1)
                layer.addSublayer(glow)
            }
        }

        required init?(coder: NSCoder) { return nil }

        func apply(accent: UIColor, wash: UIColor, moving: Bool) {
            CATransaction.begin()
            CATransaction.setAnimationDuration(UIAccessibility.isReduceMotionEnabled ? 0 : 0.55)
            leading.colors = [accent.cgColor, accent.withAlphaComponent(0).cgColor]
            trailing.colors = [wash.cgColor, wash.withAlphaComponent(0).cgColor]
            CATransaction.commit()
            self.moving = moving
            setNeedsLayout()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            setNeedsLayout()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard bounds.width > 0, bounds.height > 0 else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            defer { CATransaction.commit() }
            place(leading, x: 0.18, y: 0.32, distance: 0.56, duration: 13)
            place(trailing, x: 0.88, y: 0.82, distance: -0.65, duration: 17)
        }

        private func place(_ glow: CAGradientLayer, x: CGFloat, y: CGFloat, distance: CGFloat, duration: Double) {
            let side = min(1050, max(bounds.width * 1.58, bounds.height * 0.89))
            glow.bounds = CGRect(x: 0, y: 0, width: side, height: side)
            glow.position = CGPoint(x: x * bounds.width, y: y * bounds.height)
            let key = "drift"
            guard moving && window != nil else {
                if let visible = glow.presentation() { glow.transform = visible.transform }
                glow.removeAnimation(forKey: key)
                return
            }
            guard glow.animation(forKey: key) == nil else { return }
            let drift = CABasicAnimation(keyPath: "transform.translation.x")
            drift.fromValue = 0
            drift.timeOffset = duration * min(1, abs(Double(glow.transform.m41 / (min(bounds.width, 700) * distance))))
            drift.toValue = min(bounds.width, 700) * distance
            drift.duration = duration
            drift.timingFunction = CAMediaTimingFunction(name: .linear)
            drift.autoreverses = true
            drift.repeatCount = .infinity
            glow.add(drift, forKey: key)
        }
    }
}
