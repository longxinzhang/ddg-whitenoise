import AppIntents
import WidgetKit

struct TogglePlaybackIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource = "切换白噪音播放"
    static var description = IntentDescription("播放或暂停白噪音")
    static var openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult {
        #if APP_EXTENSION
        SharedPlaybackState.toggleStoredPlayback()
        SharedPlaybackState.postPlaybackCommandNotification()
        WidgetCenter.shared.reloadAllTimelines()
        #else
        AudioManager.shared.toggle()
        #endif

        return .result()
    }
}
