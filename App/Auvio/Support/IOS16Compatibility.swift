import SwiftUI
import UIKit
import WidgetKit
import Perception

// SwiftUI invokes reader closures after the parent's body has returned. Subscribe
// inside each closure so model changes still redraw its contents on iOS 16.
struct TrackedGeometryReader<Content: View>: View {
    @ViewBuilder let content: (GeometryProxy) -> Content

    var body: some View {
        GeometryReader { proxy in
            WithPerceptionTracking { content(proxy) }
        }
    }
}

struct TrackedScrollViewReader<Content: View>: View {
    @ViewBuilder let content: (ScrollViewProxy) -> Content

    var body: some View {
        ScrollViewReader { proxy in
            WithPerceptionTracking { content(proxy) }
        }
    }
}

private struct IOS16GeometryPreference<Value: Equatable>: PreferenceKey {
    static var defaultValue: Value? { nil }
    static func reduce(value: inout Value?, nextValue: () -> Value?) { value = nextValue() ?? value }
}
private struct IOS16GeometryChange<Value: Equatable>: ViewModifier {
    let transform: (GeometryProxy) -> Value
    let action: (Value) -> Void
    func body(content: Content) -> some View {
        WithPerceptionTracking {

        content.background(GeometryReader { proxy in
            Color.clear.preference(key: IOS16GeometryPreference<Value>.self, value: transform(proxy))
        }).onPreferenceChange(IOS16GeometryPreference<Value>.self) { if let value = $0 { action(value) } }

        }
    }
}
private struct IOS16Change<Value: Equatable>: ViewModifier {
    let value: Value
    let initial: Bool
    let action: (Value, Value) -> Void
    @State private var previous: Value?
    @State private var hasAppeared = false
    func body(content: Content) -> some View {
        WithPerceptionTracking {

        content.onAppear { guard !hasAppeared else { return }; hasAppeared = true; let old = previous ?? value; if initial { action(old, value) }; previous = value }
            .onChange(of: value) { newValue in
                let old = previous ?? newValue
                previous = newValue
                if old != newValue { action(old, newValue) }
            }

        }
    }
}
private struct IOS16InitialChange<Value: Equatable>: ViewModifier {
    let value: Value
    let initial: Bool
    let action: () -> Void
    @State private var hasAppeared = false
    func body(content: Content) -> some View {
        WithPerceptionTracking {

        content.onAppear { guard !hasAppeared else { return }; hasAppeared = true; if initial { action() } }
            .onChange(of: value) { _ in action() }

        }
    }
}
enum AuvioContentMarginPlacement: Equatable { case scrollContent, scrollIndicators }
enum AuvioScrollBounceBehavior: Equatable { case always, basedOnSize }
enum AuvioScrollTargetBehavior: Equatable { case viewAligned, paging }
enum AuvioPresentationAdaptation { case popover }
enum AuvioFeedback { case selection }
enum AuvioSymbolEffect { case pulse, variableColorIterative }
enum AuvioAnimations {
    static func spring(duration: Double) -> Animation {
        if #available(iOS 17.0, *) { return .spring(duration: duration) }
        return .interpolatingSpring(stiffness: 180, damping: 24)
    }
    static func snappy(duration: Double) -> Animation {
        if #available(iOS 17.0, *) { return .snappy(duration: duration) }
        return .spring(response: duration, dampingFraction: 0.86)
    }
}
extension View {
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    func auvioOnChange<Value: Equatable>(of value: Value, _ action: @escaping (Value) -> Void) -> some View {
        modifier(IOS16Change(value: value, initial: false) { _, newValue in action(newValue) })
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioListSectionSpacing(_ spacing: CGFloat) -> some View {
        if #available(iOS 17.0, *) { self.listSectionSpacing(spacing) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioNavigationDestination<Item: Hashable, Destination: View>(
        item: Binding<Item?>,
        @ViewBuilder destination: @escaping (Item) -> Destination
    ) -> some View {
        if #available(iOS 17.0, *) {
            self.navigationDestination(item: item, destination: destination)
        } else {
            self.navigationDestination(isPresented: Binding(
                get: { item.wrappedValue != nil },
                set: { if !$0 { item.wrappedValue = nil } }
            )) {
                if let value = item.wrappedValue { destination(value) }
            }
        }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioAnimation<Transformed: View>(
        _ animation: Animation?,
        @ViewBuilder body: (Self) -> Transformed
    ) -> some View {
        body(self).animation(animation)
    }

    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    func auvioOnChange<Value: Equatable>(of value: Value, _ action: @escaping () -> Void) -> some View {
        modifier(IOS16InitialChange(value: value, initial: false, action: action))
    }
    func auvioOnChange<Value: Equatable>(of value: Value, _ action: @escaping (Value, Value) -> Void) -> some View {
        modifier(IOS16Change(value: value, initial: false, action: action))
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    func auvioOnChange<Value: Equatable>(of value: Value, initial: Bool, _ action: @escaping (Value, Value) -> Void) -> some View {
        modifier(IOS16Change(value: value, initial: initial, action: action))
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    func auvioOnChange<Value: Equatable>(of value: Value, initial: Bool, _ action: @escaping () -> Void) -> some View {
        modifier(IOS16InitialChange(value: value, initial: initial, action: action))
    }
    @available(iOS, introduced: 16.0, obsoleted: 18.0)
    func onGeometryChange<Value: Equatable>(for type: Value.Type, of transform: @escaping (GeometryProxy) -> Value, action: @escaping (Value) -> Void) -> some View {
        modifier(IOS16GeometryChange(transform: transform, action: action))
    }
    @available(iOS, introduced: 16.0, obsoleted: 18.0)
    func onGeometryChange<Value: Equatable>(for type: Value.Type, _ transform: @escaping (GeometryProxy) -> Value, action: @escaping (Value) -> Void) -> some View {
        modifier(IOS16GeometryChange(transform: transform, action: action))
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioPresentationBackground<Style: ShapeStyle>(_ style: Style) -> some View {
        if #available(iOS 16.4, *) { self.presentationBackground(style) } else { background(style) }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioPresentationBackground<Background: View>(@ViewBuilder _ background: () -> Background) -> some View {
        if #available(iOS 16.4, *) { self.presentationBackground(alignment: .center) { background() } } else { self.background(content: background) }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioPresentationCornerRadius(_ radius: CGFloat?) -> some View {
        if #available(iOS 16.4, *) { self.presentationCornerRadius(radius) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioPresentationCompactAdaptation(_ adaptation: AuvioPresentationAdaptation) -> some View {
        if #available(iOS 16.4, *) { self.presentationCompactAdaptation(.popover) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func contentMargins(_ edges: Edge.Set = .all, _ length: CGFloat?, for placement: AuvioContentMarginPlacement) -> some View {
        if #available(iOS 17.0, *) {
            switch placement {
            case .scrollContent: self.contentMargins(edges, length, for: .scrollContent)
            case .scrollIndicators: self.contentMargins(edges, length, for: .scrollIndicators)
            }
        } else if placement == .scrollContent {
            // The tab shell already reserves space for the player and tab bar.
            // Outer bottom padding here would shorten the visible scroll viewport.
            padding(edges.subtracting(.bottom), length ?? 0)
        } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 16.4)
    @ViewBuilder func scrollBounceBehavior(_ behavior: AuvioScrollBounceBehavior) -> some View {
        if #available(iOS 16.4, *) { self.scrollBounceBehavior(behavior == .basedOnSize ? SwiftUI.ScrollBounceBehavior.basedOnSize : SwiftUI.ScrollBounceBehavior.always) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioScrollTargetLayout(isEnabled: Bool = true) -> some View {
        if #available(iOS 17.0, *) { self.scrollTargetLayout(isEnabled: isEnabled) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioScrollTargetBehavior(_ behavior: AuvioScrollTargetBehavior) -> some View {
        if #available(iOS 17.0, *) {
            switch behavior {
            case .viewAligned: self.scrollTargetBehavior(.viewAligned)
            case .paging: self.scrollTargetBehavior(.paging)
            }
        } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioScrollClipDisabled(_ disabled: Bool = true) -> some View {
        if #available(iOS 17.0, *) { self.scrollClipDisabled(disabled) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioSafeAreaPadding(_ insets: EdgeInsets) -> some View {
        if #available(iOS 17.0, *) { self.safeAreaPadding(insets) } else { padding(insets) }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func auvioContainerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center, _ length: @escaping (CGFloat, Axis) -> CGFloat) -> some View {
        if #available(iOS 17.0, *) { self.containerRelativeFrame(axes, alignment: alignment, length) }
        else {
            GeometryReader { proxy in
                let width = axes.contains(.horizontal) ? length(proxy.size.width, .horizontal) : nil
                let height = axes.contains(.vertical) ? length(proxy.size.height, .vertical) : nil
                self.frame(width: width, height: height, alignment: alignment).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
            }
        }
    }
    @ViewBuilder
    func auvioSensoryFeedback<Value: Equatable>(_ feedback: AuvioFeedback, trigger: Value) -> some View {
        if #available(iOS 17.0, *) {
            switch feedback {
            case .selection:
                sensoryFeedback(.selection, trigger: trigger) { _, _ in
                    UserDefaults.standard.object(forKey: "appearance.haptics") as? Bool != false
                }
            }
        } else {
            onChange(of: trigger) { _ in
                if UserDefaults.standard.object(forKey: "appearance.haptics") as? Bool != false {
                    UISelectionFeedbackGenerator().selectionChanged()
                }
            }
        }
    }
    @ViewBuilder
    func auvioSymbolEffect(_ effect: AuvioSymbolEffect, isActive: Bool = true, repeating: Bool = false) -> some View {
        if #available(iOS 17.0, *) {
            switch effect {
            case .pulse:
                if repeating { symbolEffect(.pulse, options: .repeating, isActive: isActive) }
                else { symbolEffect(.pulse, isActive: isActive) }
            case .variableColorIterative: symbolEffect(.variableColor.iterative, isActive: isActive)
            }
        } else { self }
    }
    @ViewBuilder
    func auvioReplaceTransition() -> some View {
        if #available(iOS 17.0, *) { contentTransition(.symbolEffect(.replace)) }
        else { contentTransition(.opacity) }
    }
    @ViewBuilder
    func auvioNumericTextTransition(value: Double) -> some View {
        if #available(iOS 17.0, *) { contentTransition(.numericText(value: value)) }
        else { contentTransition(.opacity) }
    }
}