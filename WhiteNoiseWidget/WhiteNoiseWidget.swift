import SwiftUI
import UIKit
import WidgetKit

struct WhiteNoiseEntry: TimelineEntry {
    let date: Date
    let isPlaying: Bool
}

struct WhiteNoiseProvider: TimelineProvider {
    func placeholder(in context: Context) -> WhiteNoiseEntry {
        WhiteNoiseEntry(date: .now, isPlaying: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (WhiteNoiseEntry) -> Void) {
        completion(WhiteNoiseEntry(date: .now, isPlaying: SharedPlaybackState.isPlaying))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WhiteNoiseEntry>) -> Void) {
        let entry = WhiteNoiseEntry(date: .now, isPlaying: SharedPlaybackState.isPlaying)
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct WhiteNoiseWidgetView: View {
    let entry: WhiteNoiseEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.clear

            Button(intent: TogglePlaybackIntent()) {
                Image(systemName: entry.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: iconSize * 0.45, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: iconSize, height: iconSize)
                    .background(.black.opacity(0.32), in: Circle())
                    .overlay(Circle().stroke(.white.opacity(0.22), lineWidth: 1))
                    .shadow(color: .black.opacity(0.24), radius: 10, x: 0, y: 4)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(entry.isPlaying ? "暂停白噪音" : "播放白噪音")
            .padding(buttonPadding)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    @ViewBuilder
    private var widgetBackground: some View {
        if let image = widgetBackgroundImage {
            GeometryReader { proxy in
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
                    .overlay(Color.black.opacity(family == .systemLarge ? 0.38 : 0.44))
            }
        } else {
            Color(red: 0.10, green: 0.10, blue: 0.18)
        }
    }

    private var widgetBackgroundImage: UIImage? {
        guard let url = Bundle.main.url(forResource: "widget-background", withExtension: "jpg") else {
            return nil
        }

        return UIImage(contentsOfFile: url.path)
    }

    private var iconSize: CGFloat {
        switch family {
        case .systemLarge:
            54
        case .systemMedium:
            48
        default:
            44
        }
    }

    private var buttonPadding: CGFloat {
        switch family {
        case .systemLarge:
            22
        case .systemMedium:
            18
        default:
            14
        }
    }
}

struct WhiteNoiseWidget: Widget {
    let kind = "WhiteNoiseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WhiteNoiseProvider()) { entry in
            WhiteNoiseWidgetView(entry: entry)
        }
        .configurationDisplayName("白噪音")
        .description("播放或暂停白噪音")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

@main
struct WhiteNoiseWidgetBundle: WidgetBundle {
    var body: some Widget {
        WhiteNoiseWidget()
    }
}
