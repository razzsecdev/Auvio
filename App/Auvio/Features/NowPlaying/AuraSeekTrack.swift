import SwiftUI

/// The rail uses horizontal time. Using trim(from:to:) would measure arc length
/// instead and put the bead ahead of the user's finger near the ends.
enum AuraCurve {
    static let height: CGFloat = 84
    static let middle: CGFloat = height - 20

    static func depth(width: CGFloat) -> CGFloat {
        min(46, max(0, width * 0.13))
    }

    static func point(at fraction: Double, width: CGFloat) -> CGPoint {
        let t = CGFloat(min(max(fraction, 0), 1))
        let u = 2 * t - 1
        return CGPoint(x: width * t, y: middle - depth(width: width) * u * u)
    }

    /// Extend the same quadratic through both gutters. The centre of the
    /// artwork and the centre of the seekable part have the same tangent.
    static func bannerDrop(width: CGFloat) -> CGFloat {
        let track = width - NowPlayingLayout.gutter * 2
        guard track > NowPlayingLayout.thumbSize else { return 0 }
        let ratio = width / track
        return depth(width: track) * ratio * ratio
    }

    static func addEdge(to path: inout Path, rect: CGRect, middle: CGFloat, depth: CGFloat) {
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: middle - depth),
                          control: CGPoint(x: rect.midX, y: middle + depth))
    }
}

/// The mini player's artwork must be rectangular again at the end of docking.
struct AuraArtworkMask: Shape {
    var share: CGFloat

    var animatableData: CGFloat {
        get { share }
        set { share = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let drop = min(rect.height, AuraCurve.bannerDrop(width: rect.width)) * min(max(share, 0), 1)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - drop))
        AuraCurve.addEdge(to: &path, rect: rect, middle: rect.maxY, depth: drop)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

private struct AuraRail: Shape {
    func path(in rect: CGRect) -> Path {
        let depth = AuraCurve.depth(width: rect.width)
        let centre = rect.minY + AuraCurve.middle
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: centre - depth))
        AuraCurve.addEdge(to: &path, rect: rect, middle: centre, depth: depth)
        return path
    }
}

/// The parent slider owns the drag, cancellation, VoiceOver and seek logic.
struct AuraSeekTrack: View {
    let value: Double
    let accent: Color
    let loading: Bool
    let window: ClosedRange<Double>?
    let dragTime: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let point = AuraCurve.point(at: value, width: width)
            let stroke = StrokeStyle(lineWidth: 4, lineCap: .round)
            ZStack(alignment: .topLeading) {
                AuraRail().stroke(.black.opacity(0.24), lineWidth: 6)
                AuraRail().stroke(.white.opacity(0.43), style: stroke)
                if let window, window.upperBound > window.lowerBound {
                    let start = AuraCurve.point(at: window.lowerBound, width: width).x
                    let end = AuraCurve.point(at: window.upperBound, width: width).x
                    AuraRail().stroke(.white.opacity(0.65), style: stroke)
                        .mask(alignment: .leading) {
                            Rectangle().frame(width: max(end - start, 0)).offset(x: start)
                        }
                }
                if loading {
                    SliderSheen(reduceMotion: reduceMotion)
                        .mask(AuraRail().stroke(style: stroke))
                } else {
                    AuraRail()
                        .stroke(LinearGradient(colors: [accent, .white, accent],
                                               startPoint: .leading, endPoint: .trailing), style: stroke)
                        .mask(alignment: .leading) {
                            Rectangle().frame(width: point.x)
                        }
                        .shadow(color: accent.opacity(0.9), radius: 6)
                    Circle().fill(.white)
                        .frame(width: 10, height: 10)
                        .padding(6)
                        .modifier(AuvioGlass(shape: Circle(), tint: accent))
                        .overlay(Circle().strokeBorder(.white.opacity(0.94), lineWidth: 1.2))
                        .shadow(color: accent.opacity(0.8), radius: 8)
                        .scaleEffect(dragTime == nil ? 1 : 1.38)
                        .position(point)
                    if let dragTime {
                        Text(dragTime)
                            .font(.footnote.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12).frame(height: 32)
                            .background(.black.opacity(0.58), in: Capsule())
                            .modifier(AuvioGlass(shape: Capsule()))
                            .fixedSize()
                            .position(x: min(max(point.x, 42), max(width - 42, 42)), y: point.y - 44)
                    }
                }
            }
        }
    }
}
