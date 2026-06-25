import SwiftUI

struct ContentView: View {
    @StateObject private var audioManager = AudioManager.shared

    var body: some View {
        ZStack {
            Color(red: 0.10, green: 0.10, blue: 0.18)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                LoopingVideoView(resourceName: "forest", resourceExtension: "mp4")
                    .frame(height: 360)
                    .blur(radius: 7)
                    .opacity(0.56)
                    .overlay(
                        LinearGradient(
                            colors: [
                                Color(red: 0.10, green: 0.10, blue: 0.18),
                                Color(red: 0.10, green: 0.10, blue: 0.18).opacity(0.52),
                                Color.black.opacity(0.58)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .clipped()
                    .allowsHitTesting(false)
            }
            .ignoresSafeArea()

            VStack {
                Spacer()

                HStack(spacing: 14) {
                    Button {
                        audioManager.toggle()
                    } label: {
                        Image(systemName: audioManager.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 32, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 78, height: 78)
                            .background(.white.opacity(0.18), in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(audioManager.isPlaying ? "暂停白噪音" : "播放白噪音")

                    Button {
                        audioManager.toggleShutdownTimer()
                    } label: {
                        VStack(spacing: 3) {
                            Text(audioManager.shutdownDate == nil ? "定时关闭" : "取消定时")
                                .font(.system(size: 15, weight: .semibold))

                            TimerStatusText(
                                shutdownDate: audioManager.shutdownDate,
                                defaultTitle: audioManager.selectedShutdownDuration.title
                            )
                        }
                        .foregroundStyle(.white)
                        .frame(width: 112, height: 58)
                        .background(.white.opacity(0.16), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Menu {
                        ForEach(ShutdownDuration.allCases) { duration in
                            Button {
                                audioManager.setShutdownDuration(duration)
                            } label: {
                                Label(
                                    duration.title,
                                    systemImage: audioManager.selectedShutdownDuration == duration ? "checkmark" : "clock"
                                )
                            }
                        }
                    } label: {
                        Image(systemName: "chevron.up")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(.white.opacity(0.16), in: Circle())
                    }
                    .accessibilityLabel("选择定时关闭时间")
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 42)
            }
        }
        .onAppear {
            audioManager.configure()
        }
    }
}

private struct TimerStatusText: View {
    let shutdownDate: Date?
    let defaultTitle: String

    var body: some View {
        if let shutdownDate {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(remainingText(until: shutdownDate, now: context.date))
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.72))
            }
        } else {
            Text(defaultTitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.72))
        }
    }

    private func remainingText(until date: Date, now: Date) -> String {
        let remaining = max(0, Int(date.timeIntervalSince(now)))
        let hours = remaining / 3600
        let minutes = remaining % 3600 / 60
        let seconds = remaining % 60

        if hours > 0 {
            return "\(hours):\(String(format: "%02d", minutes)):\(String(format: "%02d", seconds))"
        }

        return "\(minutes):\(String(format: "%02d", seconds))"
    }
}

#Preview {
    ContentView()
}
