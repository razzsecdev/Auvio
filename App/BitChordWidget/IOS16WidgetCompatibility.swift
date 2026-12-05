import WidgetKit

// Widget configuration margins became customizable in iOS 17. Keep the original edge-to-edge
// widget layout on iOS 16, where the system does not expose this modifier.
extension WidgetConfiguration {
    @available(iOS, introduced: 16.0, obsoleted: 17.0)
    func contentMarginsDisabled() -> some WidgetConfiguration { self }
}
