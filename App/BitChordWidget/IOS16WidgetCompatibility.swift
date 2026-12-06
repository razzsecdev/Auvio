import SwiftUI

// iOS 16 uses the system's default widget content margins. Keep the existing edge-to-edge layout
// on iOS 17 and later, where WidgetKit exposes a modifier to disable those margins.
extension WidgetConfiguration {
    func bitChordContentMarginsDisabled() -> some WidgetConfiguration {
        if #available(iOS 17.0, *) {
            return self.contentMarginsDisabled()
        }
        return self
    }
}
