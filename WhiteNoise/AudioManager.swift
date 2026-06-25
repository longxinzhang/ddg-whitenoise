import AVFoundation
import Combine
import CoreFoundation
import MediaPlayer
import UIKit
import WidgetKit

enum ShutdownDuration: TimeInterval, CaseIterable, Identifiable {
    case thirtyMinutes = 1800
    case oneHour = 3600
    case twoHours = 7200
    case fiveHours = 18000

    var id: TimeInterval { rawValue }

    var title: String {
        switch self {
        case .thirtyMinutes:
            "30分钟"
        case .oneHour:
            "1小时"
        case .twoHours:
            "2小时"
        case .fiveHours:
            "5小时"
        }
    }
}

final class AudioManager: NSObject, ObservableObject {
    static let shared = AudioManager()

    @Published private(set) var isPlaying = false
    @Published var selectedShutdownDuration: ShutdownDuration = .oneHour
    @Published private(set) var shutdownDate: Date?

    private var player: AVAudioPlayer?
    private var shutdownTimer: Timer?
    private var didConfigure = false
    private var didConfigureRemoteCommands = false
    private var wasInterruptedWhilePlaying = false

    private override init() {
        super.init()
    }

    func configure() {
        guard !didConfigure else { return }
        didConfigure = true

        configureAudioSession()
        preparePlayer()
        configureRemoteCommands()
        observeAudioInterruptions()
        observeExternalPlaybackCommands()
        isPlaying = false
        SharedPlaybackState.setIsPlaying(false)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func toggle() {
        isPlaying ? pause() : play()
    }

    func play() {
        configure()

        guard let player else { return }
        guard activateAudioSession() else { return }

        if !player.isPlaying {
            guard player.play() else {
                publish(isPlaying: false)
                return
            }
        }

        publish(isPlaying: true)
    }

    func pause(cancelShutdown: Bool = true) {
        if player?.isPlaying == true {
            player?.pause()
        }

        if cancelShutdown {
            cancelShutdownTimer()
        }

        publish(isPlaying: false)
    }

    func toggleShutdownTimer() {
        shutdownDate == nil ? scheduleShutdownTimer() : cancelShutdownTimer()
    }

    func setShutdownDuration(_ duration: ShutdownDuration) {
        selectedShutdownDuration = duration

        if shutdownDate != nil {
            scheduleShutdownTimer()
        }
    }

    func cancelShutdownTimer() {
        shutdownTimer?.invalidate()
        shutdownTimer = nil
        shutdownDate = nil
    }

    private func scheduleShutdownTimer() {
        shutdownTimer?.invalidate()

        let interval = selectedShutdownDuration.rawValue
        shutdownDate = Date().addingTimeInterval(interval)
        shutdownTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
            DispatchQueue.main.async {
                self?.shutdownDate = nil
                self?.pause(cancelShutdown: false)
            }
        }
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()

        do {
            try session.setCategory(.playback, mode: .default)
        } catch {
            assertionFailure("Failed to configure audio session: \(error.localizedDescription)")
        }
    }

    private func activateAudioSession() -> Bool {
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            return true
        } catch {
            assertionFailure("Failed to activate audio session: \(error.localizedDescription)")
            return false
        }
    }

    private func preparePlayer() {
        guard player == nil else { return }

        guard let url = Bundle.main.url(forResource: "whitenoise", withExtension: "mp3") else {
            assertionFailure("Missing bundled whitenoise.mp3")
            return
        }

        do {
            let audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer.numberOfLoops = -1
            audioPlayer.prepareToPlay()
            player = audioPlayer
        } catch {
            assertionFailure("Failed to load whitenoise.mp3: \(error.localizedDescription)")
        }
    }

    private func configureRemoteCommands() {
        guard !didConfigureRemoteCommands else { return }
        didConfigureRemoteCommands = true

        let commandCenter = MPRemoteCommandCenter.shared()
        commandCenter.playCommand.isEnabled = true
        commandCenter.pauseCommand.isEnabled = true
        commandCenter.togglePlayPauseCommand.isEnabled = true

        commandCenter.playCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async {
                self?.play()
            }
            return .success
        }

        commandCenter.pauseCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async {
                self?.pause()
            }
            return .success
        }

        commandCenter.togglePlayPauseCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async {
                self?.toggle()
            }
            return .success
        }
    }

    private func observeAudioInterruptions() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance()
        )
    }

    private func observeExternalPlaybackCommands() {
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer else { return }

                let manager = Unmanaged<AudioManager>.fromOpaque(observer).takeUnretainedValue()
                DispatchQueue.main.async {
                    manager.applySharedPlaybackState()
                }
            },
            SharedPlaybackState.notificationName as CFString,
            nil,
            .deliverImmediately
        )
    }

    private func applySharedPlaybackState() {
        SharedPlaybackState.isPlaying ? play() : pause()
    }

    @objc private func handleAudioInterruption(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.processAudioInterruption(notification)
        }
    }

    private func processAudioInterruption(_ notification: Notification) {
        guard
            let userInfo = notification.userInfo,
            let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
            let type = AVAudioSession.InterruptionType(rawValue: typeValue)
        else {
            return
        }

        switch type {
        case .began:
            wasInterruptedWhilePlaying = isPlaying
            publish(isPlaying: false)
        case .ended:
            let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)

            if wasInterruptedWhilePlaying && options.contains(.shouldResume) {
                play()
            }

            wasInterruptedWhilePlaying = false
        @unknown default:
            break
        }
    }

    private func publish(isPlaying: Bool) {
        self.isPlaying = isPlaying
        SharedPlaybackState.setIsPlaying(isPlaying)
        updateNowPlayingInfo()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func updateNowPlayingInfo() {
        var nowPlayingInfo: [String: Any] = [
            MPMediaItemPropertyTitle: "白噪音",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]

        if let artwork = nowPlayingArtwork() {
            nowPlayingInfo[MPMediaItemPropertyArtwork] = artwork
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }

    private func nowPlayingArtwork() -> MPMediaItemArtwork? {
        guard
            let url = Bundle.main.url(forResource: "forest-artwork", withExtension: "jpg"),
            let image = UIImage(contentsOfFile: url.path)
        else {
            return nil
        }

        return MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }
}
