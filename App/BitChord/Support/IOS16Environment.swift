import BitChordCore
import Lyrics
import SwiftUI

private struct AppModelEnvironmentKey: EnvironmentKey { static let defaultValue: AppModel? = nil }
private struct OptionalAppModelEnvironmentKey: EnvironmentKey { static let defaultValue: AppModel? = nil }
private struct AppRouterEnvironmentKey: EnvironmentKey { static let defaultValue: AppRouter? = nil }
private struct PlayerControllerEnvironmentKey: EnvironmentKey { static let defaultValue: PlayerController? = nil }
private struct OptionalPlayerControllerEnvironmentKey: EnvironmentKey { static let defaultValue: PlayerController? = nil }
private struct AppSettingsEnvironmentKey: EnvironmentKey { static let defaultValue: AppSettings? = nil }
private struct LikeStateEnvironmentKey: EnvironmentKey { static let defaultValue: LikeState? = nil }
private struct SearchHistoryEnvironmentKey: EnvironmentKey { static let defaultValue: SearchHistory? = nil }
private struct LyricsSessionEnvironmentKey: EnvironmentKey { static let defaultValue: LyricsSession? = nil }
private struct LyricsTranslationEnvironmentKey: EnvironmentKey { static let defaultValue: LyricsTranslationController? = nil }
private struct LyricsShareEnvironmentKey: EnvironmentKey { static let defaultValue: LyricsShareController? = nil }

// SwiftUI may read the old environment value while installing an override.
// Require the dependency only when a view actually uses it.
@propertyWrapper
struct RequiredEnvironment<Value>: DynamicProperty {
    @Environment private var value: Value?

    init(_ keyPath: KeyPath<EnvironmentValues, Value?>) {
        _value = Environment(keyPath)
    }

    var wrappedValue: Value {
        guard let value else {
            preconditionFailure("Missing required BitChord environment value: \(Value.self)")
        }
        return value
    }
}

extension EnvironmentValues {
    var bitChordAppModel: AppModel? { get { self[AppModelEnvironmentKey.self] } set { self[AppModelEnvironmentKey.self] = newValue } }
    var bitChordOptionalAppModel: AppModel? { get { self[OptionalAppModelEnvironmentKey.self] } set { self[OptionalAppModelEnvironmentKey.self] = newValue } }
    var bitChordAppRouter: AppRouter? { get { self[AppRouterEnvironmentKey.self] } set { self[AppRouterEnvironmentKey.self] = newValue } }
    var bitChordPlayer: PlayerController? { get { self[PlayerControllerEnvironmentKey.self] } set { self[PlayerControllerEnvironmentKey.self] = newValue } }
    var bitChordOptionalPlayer: PlayerController? { get { self[OptionalPlayerControllerEnvironmentKey.self] } set { self[OptionalPlayerControllerEnvironmentKey.self] = newValue } }
    var bitChordSettings: AppSettings? { get { self[AppSettingsEnvironmentKey.self] } set { self[AppSettingsEnvironmentKey.self] = newValue } }
    var bitChordLikeState: LikeState? { get { self[LikeStateEnvironmentKey.self] } set { self[LikeStateEnvironmentKey.self] = newValue } }
    var bitChordSearchHistory: SearchHistory? { get { self[SearchHistoryEnvironmentKey.self] } set { self[SearchHistoryEnvironmentKey.self] = newValue } }
    var bitChordLyricsSession: LyricsSession? { get { self[LyricsSessionEnvironmentKey.self] } set { self[LyricsSessionEnvironmentKey.self] = newValue } }
    var bitChordLyricsTranslation: LyricsTranslationController? { get { self[LyricsTranslationEnvironmentKey.self] } set { self[LyricsTranslationEnvironmentKey.self] = newValue } }
    var bitChordLyricsShare: LyricsShareController? { get { self[LyricsShareEnvironmentKey.self] } set { self[LyricsShareEnvironmentKey.self] = newValue } }
}
