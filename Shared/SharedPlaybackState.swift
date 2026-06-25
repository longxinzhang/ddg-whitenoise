import CoreFoundation
import Foundation

enum SharedPlaybackState {
    static let appGroupIdentifier = "group.com.zhanglongxin.whitenoise"
    static let notificationName = "group.com.zhanglongxin.whitenoise.playbackChanged"

    private static let isPlayingKey = "isPlaying"
    private static let commandTimestampKey = "playbackCommandTimestamp"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }

    static var isPlaying: Bool {
        defaults.bool(forKey: isPlayingKey)
    }

    @discardableResult
    static func setIsPlaying(_ isPlaying: Bool) -> Bool {
        defaults.set(isPlaying, forKey: isPlayingKey)
        defaults.set(Date().timeIntervalSince1970, forKey: commandTimestampKey)
        defaults.synchronize()
        return isPlaying
    }

    @discardableResult
    static func toggleStoredPlayback() -> Bool {
        setIsPlaying(!isPlaying)
    }

    static func postPlaybackCommandNotification() {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(notificationName as CFString),
            nil,
            nil,
            true
        )
    }
}
