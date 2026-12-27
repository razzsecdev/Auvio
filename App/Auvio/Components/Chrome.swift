import AuvioCore
import SwiftUI
import Perception

// One override lets previews and layout tests exercise the iOS 16 material
// implementation on newer simulators. Availability gates still guard native glass.
private struct AuvioMaterialOnlyKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var auvioMaterialOnly: Bool {
        get { self[AuvioMaterialOnlyKey.self] }
        set { self[AuvioMaterialOnlyKey.self] = newValue }
    }
}

/// Scrub one public UIKit material per floating capsule. Unlike reducing the
/// opacity of a blur view, this changes the blur itself and leaves icons sharp.
private struct DockMaterial: UIViewRepresentable {
    let dark: Bool
    let strength: Double

    final class Lens: UIVisualEffectView {
        private var animator: UIViewPropertyAnimator?
        private var style: UIBlurEffect.Style = .systemUltraThinMaterialDark
        private var fraction: CGFloat = 0

        override func layoutSubviews() {
            super.layoutSubviews()
            layer.cornerRadius = min(bounds.width, bounds.height) / 2
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            resetLens()
            if window != nil { applyLens() }
        }

        func configure(dark: Bool, strength: Double) {
            let next: UIBlurEffect.Style = dark ? .systemUltraThinMaterialDark : .systemUltraThinMaterialLight
            if style != next {
                resetLens()
                style = next
            }
            let amount = CGFloat(0.20 + min(1, max(0, strength)) * 0.49)
            guard fraction != amount || animator == nil else { return }
            fraction = amount
            if window != nil { applyLens() }
        }

        private func applyLens() {
            if animator == nil {
                let blur = UIBlurEffect(style: style)
                let transition = UIViewPropertyAnimator(duration: 1, curve: .linear) { [weak self] in
                    self?.effect = blur
                }
                transition.scrubsLinearly = true
                animator = transition
            }
            animator?.fractionComplete = fraction
        }

        func resetLens() {
            animator?.stopAnimation(true)
            animator = nil
            effect = nil
        }
    }

    func makeUIView(context: Context) -> Lens {
        let lens = Lens(effect: nil)
        lens.clipsToBounds = true
        lens.isUserInteractionEnabled = false
        return lens
    }

    func updateUIView(_ lens: Lens, context: Context) {
        lens.configure(dark: dark, strength: strength)
    }

    static func dismantleUIView(_ lens: Lens, coordinator: ()) { lens.resetLens() }
}

struct AuvioGlass<S: InsettableShape>: ViewModifier {
    let shape: S
    @Environment(\.auvioMaterialOnly) private var materialOnly
    var reduceBlur = false
    var tint: Color?
    var interactive = false
    var floatingCapsule = false
    @AppStorage("appearance.liquidGlass") private var glass = true
    @AppStorage("appearance.glassStrength") private var strength = 0.55
    @AppStorage("appearance.energySaver") private var saver = false
    @AppStorage("reduce_dynamic_blur") private var simplified = false
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme

    private var glassTint: Color {
        (tint ?? (scheme == .dark ? Color.black : Color.white)).opacity(strength * 0.24)
    }

    @ViewBuilder func body(content: Content) -> some View {
        if !glass || reduceBlur || simplified || opaque || saver || contrast == .increased {
            content.background(AppTheme.surface, in: shape)
        } else if #available(iOS 26, *), !materialOnly {
            let material = Glass.regular.tint(glassTint)
            content.glassEffect(interactive ? material.interactive() : material, in: shape)
        } else {
            // One live material per surface. Paint the lens highlights inside
            // the rim so the effect never expands the button or its hit area.
            let dark = scheme == .dark
            let floor = dark ? Color.black : Color.white
            content
                .background {
                    Group {
                        if floatingCapsule {
                            DockMaterial(dark: dark, strength: strength)
                        } else {
                            shape.fill(.ultraThinMaterial)
                        }
                    }
                        .overlay(shape.fill(floor.opacity(floatingCapsule
                            ? (dark ? 0.32 : 0.46) + strength * 0.06
                            : (dark ? 0.25 : 0.38) + strength * 0.10)))
                        .overlay(shape.fill((tint ?? .clear).opacity(strength * 0.16)))
                        .overlay {
                            shape.fill(LinearGradient(stops: [
                                .init(color: .white.opacity(dark ? 0.20 : 0.52), location: 0),
                                .init(color: .white.opacity(dark ? 0.04 : 0.10), location: 0.14),
                                .init(color: .clear, location: 0.42),
                                .init(color: floor.opacity(0.09), location: 0.88),
                                .init(color: .white.opacity(0.10), location: 1)
                            ], startPoint: .top, endPoint: .bottom))
                        }
                        .allowsHitTesting(false)
                }
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(stops: [
                            .init(color: .white.opacity(dark ? 0.69 : 1), location: 0),
                            .init(color: .primary.opacity(0.12), location: 0.26),
                            .init(color: .white.opacity(0.26), location: 0.50),
                            .init(color: .primary.opacity(0.15), location: 0.76),
                            .init(color: .white.opacity(dark ? 0.55 : 1), location: 1)
                        ], startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: floatingCapsule ? 1 : 0.75
                    )
                    .allowsHitTesting(false)
                }
        }
    }

    init(shape: S, reduceBlur: Bool = false, tint: Color? = nil, interactive: Bool = false,
         floatingCapsule: Bool = false) {
        self.shape = shape
        self.reduceBlur = reduceBlur
        self.tint = tint
        self.interactive = interactive
        self.floatingCapsule = floatingCapsule
    }
}

struct AuvioGlassGroup<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content
    @Environment(\.auvioMaterialOnly) private var materialOnly

    @ViewBuilder var body: some View {
        if #available(iOS 26, *), !materialOnly {
            GlassEffectContainer(spacing: spacing) { content() }
        } else {
            content()
        }
    }
}

struct AuvioMotion: DynamicProperty {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @AppStorage("appearance.energySaver") private var saver = false
    @AppStorage("reduce_animation") private var minimal = false
    var enabled: Bool { !reduced && !saver && !minimal }
    var selection: Animation? { enabled ? .spring(response: 0.34, dampingFraction: 0.86) : nil }
}

struct FrostedBackground: View {
    var reduceBlur = false

    var body: some View {
        WithPerceptionTracking {

        if reduceBlur {
            Rectangle().fill(Color(.systemBackground))
        } else {
            Rectangle().fill(.bar)
        }

        }
    }
}

/// Fades the page out under the floating bars at the foot of the screen (BottomFadeScrim.kt).
struct BottomFadeScrim: View {
    var height: CGFloat = 120

    var body: some View {
        WithPerceptionTracking {

        LinearGradient(
            colors: [Color(.systemBackground).opacity(0), Color(.systemBackground).opacity(0.85)],
            startPoint: .top, endPoint: .bottom
        )
        .frame(height: height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)

        }
    }
}

/// Fades content out under the status bar (TopFadeBlur.kt).
struct TopFadeScrim: View {
    var height: CGFloat = 60

    var body: some View {
        WithPerceptionTracking {

        LinearGradient(
            colors: [Color(.systemBackground).opacity(0.9), Color(.systemBackground).opacity(0)],
            startPoint: .top, endPoint: .bottom
        )
        .frame(height: height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)

        }
    }
}

/// The search field (SearchField.kt): magnifier, text, clear button; submit runs the search.
struct SearchField: View {
    @Binding var text: String
    var prompt: String = L10n.searchHint
    var focus: FocusState<Bool>.Binding
    var onSubmit: () -> Void = {}

    var body: some View {
        WithPerceptionTracking {

        HStack(spacing: 8) {
            Image(systemName: AppSymbol.search)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 32, height: 32)
                .background(AppTab.search.lightSource.opacity(0.18), in: Circle())
                .accessibilityHidden(true)
            TextField(prompt, text: $text)
                .focused(focus)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit(onSubmit)
                .accessibilityIdentifier("search.field")
            if !text.isEmpty {
                Button {
                    text = ""
                    // Clearing is to type something else: focus and the keyboard stay (Android's
                    // focusRequester.requestFocus() + keyboardController.show()).
                    focus.wrappedValue = true
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.clearSearch)
            }
        }
        .padding(.leading, 9)
        .padding(.trailing, text.isEmpty ? 16 : 4)
        .frame(minHeight: 52)
        .modifier(AuvioGlass(shape: Capsule(), tint: AppTab.search.lightSource))
        .overlay(Capsule().strokeBorder(AppTab.search.lightSource.opacity(focus.wrappedValue ? 0.65 : 0),
                                        lineWidth: 1.2).allowsHitTesting(false))

        }
    }
}

/// The toast a queue action leaves above the mini player (QueueActionNotice.kt): "Song added to
/// queue", "Only the host can do that". It clears itself after a moment.
struct QueueNoticeView: View {
    let notice: QueueNotice

    var body: some View {
        WithPerceptionTracking {

        HStack(spacing: 8) {
            if let symbol = notice.symbol {
                Image(systemName: symbol)
            }
            Text(notice.message)
                .lineLimit(2)
        }
        .font(AppTheme.Typeface.bodySmall.weight(.semibold))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .modifier(AuvioGlass(shape: Capsule()))
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
        .accessibilityIdentifier("queueNotice")

        }
    }
}

/// Blurred, dimmed artwork filling a page's background (ArtworkBackdrop.kt), for Now Playing and
/// page headers.
struct ArtworkBackdrop: View {
    let artwork: String?
    var blurRadius: CGFloat = 60
    var dim: Double = 0.35

    var body: some View {
        WithPerceptionTracking {

        GeometryReader { proxy in
            ArtworkImage(artwork, pixels: ArtworkSize.header, cornerRadius: 0)
                .frame(width: proxy.size.width, height: proxy.size.height)
                .blur(radius: blurRadius, opaque: true)
                .overlay(Color.black.opacity(dim))
                .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)

        }
    }
}
