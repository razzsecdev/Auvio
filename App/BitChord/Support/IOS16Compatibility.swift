import SwiftUI
import UIKit
import WidgetKit
import Perception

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
enum BitChordContentMarginPlacement: Equatable { case scrollContent, scrollIndicators }
enum BitChordScrollBounceBehavior: Equatable { case always, basedOnSize }
enum BitChordScrollTargetBehavior: Equatable { case viewAligned, paging }
enum BitChordPresentationAdaptation { case popover }
enum BitChordFeedback { case selection }
enum BitChordSymbolEffect { case pulse, variableColorIterative }
enum BitChordAnimations {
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
    func bitChordOnChange<Value: Equatable>(of value: Value, _ action: @escaping (Value) -> Void) -> some View {
        modifier(IOS16Change(value: value, initial: false) { _, newValue in action(newValue) })
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordListSectionSpacing(_ spacing: CGFloat) -> some View {
        if #available(iOS 17.0, *) { self.listSectionSpacing(spacing) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordNavigationDestination<Item: Hashable, Destination: View>(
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
    @ViewBuilder func bitChordAnimation<Transformed: View>(
        _ animation: Animation?,
        @ViewBuilder body: (Self) -> Transformed
    ) -> some View {
        body(self).animation(animation)
    }

    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    func bitChordOnChange<Value: Equatable>(of value: Value, _ action: @escaping () -> Void) -> some View {
        modifier(IOS16InitialChange(value: value, initial: false, action: action))
    }
    func bitChordOnChange<Value: Equatable>(of value: Value, _ action: @escaping (Value, Value) -> Void) -> some View {
        modifier(IOS16Change(value: value, initial: false, action: action))
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    func bitChordOnChange<Value: Equatable>(of value: Value, initial: Bool, _ action: @escaping (Value, Value) -> Void) -> some View {
        modifier(IOS16Change(value: value, initial: initial, action: action))
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    func bitChordOnChange<Value: Equatable>(of value: Value, initial: Bool, _ action: @escaping () -> Void) -> some View {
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
    @ViewBuilder func bitChordPresentationBackground<Style: ShapeStyle>(_ style: Style) -> some View {
        if #available(iOS 16.4, *) { self.presentationBackground(style) } else { background(style) }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordPresentationBackground<Background: View>(@ViewBuilder _ background: () -> Background) -> some View {
        if #available(iOS 16.4, *) { self.presentationBackground(alignment: .center) { background() } } else { self.background(content: background) }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordPresentationCornerRadius(_ radius: CGFloat?) -> some View {
        if #available(iOS 16.4, *) { self.presentationCornerRadius(radius) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordPresentationCompactAdaptation(_ adaptation: BitChordPresentationAdaptation) -> some View {
        if #available(iOS 16.4, *) { self.presentationCompactAdaptation(.popover) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func contentMargins(_ edges: Edge.Set = .all, _ length: CGFloat?, for placement: BitChordContentMarginPlacement) -> some View {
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
    @ViewBuilder func scrollBounceBehavior(_ behavior: BitChordScrollBounceBehavior) -> some View {
        if #available(iOS 16.4, *) { self.scrollBounceBehavior(behavior == .basedOnSize ? SwiftUI.ScrollBounceBehavior.basedOnSize : SwiftUI.ScrollBounceBehavior.always) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordScrollTargetLayout(isEnabled: Bool = true) -> some View {
        if #available(iOS 17.0, *) { self.scrollTargetLayout(isEnabled: isEnabled) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordScrollTargetBehavior(_ behavior: BitChordScrollTargetBehavior) -> some View {
        if #available(iOS 17.0, *) {
            switch behavior {
            case .viewAligned: self.scrollTargetBehavior(.viewAligned)
            case .paging: self.scrollTargetBehavior(.paging)
            }
        } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordScrollClipDisabled(_ disabled: Bool = true) -> some View {
        if #available(iOS 17.0, *) { self.scrollClipDisabled(disabled) } else { self }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordSafeAreaPadding(_ insets: EdgeInsets) -> some View {
        if #available(iOS 17.0, *) { self.safeAreaPadding(insets) } else { padding(insets) }
    }
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    @ViewBuilder func bitChordContainerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center, _ length: @escaping (CGFloat, Axis) -> CGFloat) -> some View {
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
    func bitChordSensoryFeedback<Value: Equatable>(_ feedback: BitChordFeedback, trigger: Value) -> some View {
        if #available(iOS 17.0, *) {
            switch feedback { case .selection: sensoryFeedback(.selection, trigger: trigger) }
        } else { onChange(of: trigger) { _ in UISelectionFeedbackGenerator().selectionChanged() } }
    }
    @ViewBuilder
    func bitChordSymbolEffect(_ effect: BitChordSymbolEffect, isActive: Bool = true, repeating: Bool = false) -> some View {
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
    func bitChordReplaceTransition() -> some View {
        if #available(iOS 17.0, *) { contentTransition(.symbolEffect(.replace)) }
        else { contentTransition(.opacity) }
    }
    @ViewBuilder
    func bitChordNumericTextTransition(value: Double) -> some View {
        if #available(iOS 17.0, *) { contentTransition(.numericText(value: value)) }
        else { contentTransition(.opacity) }
    }
}