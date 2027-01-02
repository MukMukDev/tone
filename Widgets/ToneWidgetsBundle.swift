import ActivityKit
import SwiftUI
import WidgetKit

@main
struct ToneWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ToneLockScreenWidget()
        ToneLiveActivity()
    }
}

// MARK: - Lock Screen Launch Widget

private struct ToneWidgetEntry: TimelineEntry {
    let date: Date
}

private struct ToneWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> ToneWidgetEntry {
        ToneWidgetEntry(date: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (ToneWidgetEntry) -> Void) {
        completion(ToneWidgetEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ToneWidgetEntry>) -> Void) {
        completion(Timeline(entries: [ToneWidgetEntry(date: .now)], policy: .never))
    }
}

private struct ToneLockScreenWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    private let carbonCircle = Color(white: 0.10)
    private let wordmarkAccent = Color(red: 1.0, green: 247.0 / 255.0, blue: 140.0 / 255.0)

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                ZStack {
                    if renderingMode == .fullColor {
                        Circle()
                            .fill(carbonCircle)
                    } else {
                        Circle()
                            .strokeBorder(.primary.opacity(0.38), lineWidth: 1.5)
                    }
                    Text("tone")
                        .font(.custom("Rajdhani-Bold", size: 18))
                        .foregroundStyle(renderingMode == .fullColor ? wordmarkAccent : .primary)
                        .widgetAccentable()
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .padding(.horizontal, 4)
                }
            case .accessoryRectangular:
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("tone.")
                            .font(.custom("Rajdhani-Bold", size: 20))
                        Text("Soundbar")
                            .font(.custom("IBMPlexMono-Regular", size: 12))
                            .opacity(0.75)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "hifispeaker.fill")
                        .font(.system(size: 16, weight: .medium))
                        .opacity(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                Text("tone.")
                    .font(.custom("Rajdhani-Bold", size: 20))
            }
        }
        .containerBackground(.clear, for: .widget)
        .widgetURL(URL(string: "tone://open"))
    }
}

struct ToneLockScreenWidget: Widget {
    let kind = "ToneLockScreenWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ToneWidgetProvider()) { _ in
            ToneLockScreenWidgetView()
        }
        .configurationDisplayName("tone.")
        .description("Quickly open tone. directly from your Lock Screen.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular])
    }
}

// MARK: - Live Activity (Lock Screen Banner + Dynamic Island)

struct ToneLiveActivity: Widget {
    private let carbonBackground = Color(white: 0.08)
    private let carbonInk = Color(white: 0.90)
    private let carbonMuted = Color(white: 0.58)
    private let wordmarkAccent = Color(red: 1.0, green: 247.0 / 255.0, blue: 140.0 / 255.0)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ToneActivityAttributes.self) { context in
            // Lock Screen / Notification Banner
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("tone.")
                        .font(wordmarkFont(family: context.state.typographyFamily, size: 22))
                        .foregroundStyle(wordmarkAccent)
                    Spacer(minLength: 8)
                    Text(context.attributes.soundbarName)
                        .font(.custom("IBMPlexMono-Regular", size: 13))
                        .foregroundStyle(carbonMuted)
                        .lineLimit(1)
                }

                HStack(alignment: .center, spacing: 12) {
                    Text(context.state.soundStyle)
                        .font(soundStyleFont(family: context.state.typographyFamily, weight: context.state.soundStyleWeight, size: 38))
                        .foregroundStyle(carbonInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 8)
                    autoVolumeBadge(mode: context.state.autoVolumeMode, tint: carbonInk, muted: carbonMuted, large: true)
                }
                .padding(.top, 6)
                .padding(.bottom, 16)

                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(context.state.source)
                            .font(.custom("IBMPlexMono-Medium", size: 13))
                            .foregroundStyle(carbonInk)
                            .lineLimit(1)
                        if let format = context.state.audioFormat, !format.isEmpty {
                            Text(format)
                                .font(.custom("IBMPlexMono-Regular", size: 13))
                                .foregroundStyle(carbonMuted)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                    }
                    Spacer(minLength: 8)
                    if let eqSummary = eqLabel(bass: context.state.bass, treble: context.state.treble) {
                        Text(eqSummary)
                            .font(.custom("IBMPlexMono-Regular", size: 13))
                            .foregroundStyle(carbonMuted)
                            .lineLimit(1)
                            .layoutPriority(1)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)
            .padding(.bottom, 22)
            .activityBackgroundTint(carbonBackground)
            .activitySystemActionForegroundColor(carbonInk)
            .widgetURL(URL(string: "tone://open"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("tone.")
                            .font(wordmarkFont(family: context.state.typographyFamily, size: 18))
                            .foregroundStyle(wordmarkAccent)
                        Text(context.attributes.soundbarName)
                            .font(.custom("IBMPlexMono-Regular", size: 11))
                            .foregroundStyle(carbonMuted)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(context.state.source)
                            .font(.custom("IBMPlexMono-Medium", size: 12))
                            .foregroundStyle(carbonInk)
                            .lineLimit(1)
                        if let format = context.state.audioFormat, !format.isEmpty {
                            Text(format)
                                .font(.custom("IBMPlexMono-Regular", size: 10))
                                .foregroundStyle(carbonMuted)
                                .lineLimit(1)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(alignment: .center) {
                        HStack(spacing: 8) {
                            Text(context.state.soundStyle)
                                .font(soundStyleFont(family: context.state.typographyFamily, weight: context.state.soundStyleWeight, size: 22))
                                .foregroundStyle(carbonInk)
                            autoVolumeBadge(mode: context.state.autoVolumeMode, tint: carbonInk, muted: carbonMuted)
                        }
                        Spacer()
                        if let eqSummary = eqLabel(bass: context.state.bass, treble: context.state.treble) {
                            Text(eqSummary)
                                .font(.custom("IBMPlexMono-Regular", size: 11))
                                .foregroundStyle(carbonMuted)
                        }
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                Text("tone.")
                    .font(wordmarkFont(family: context.state.typographyFamily, size: 13))
                    .foregroundStyle(wordmarkAccent)
            } compactTrailing: {
                HStack(spacing: 4) {
                    Text(context.state.soundStyle)
                        .font(.custom("IBMPlexMono-Medium", size: 12))
                        .foregroundStyle(carbonInk)
                        .lineLimit(1)
                    if context.state.autoVolumeMode == "night" {
                        Image(systemName: "moon.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(carbonInk)
                    }
                }
            } minimal: {
                if context.state.autoVolumeMode == "night" {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(carbonInk)
                } else {
                    Text("t.")
                        .font(wordmarkFont(family: context.state.typographyFamily, size: 13))
                        .foregroundStyle(wordmarkAccent)
                }
            }
            .widgetURL(URL(string: "tone://open"))
        }
    }

    private func wordmarkFont(family: String, size: CGFloat) -> Font {
        switch family {
        case "mono":
            .custom("IBMPlexMono-Bold", size: size * 0.92)
        case "rounded":
            .system(size: size, weight: .bold, design: .rounded)
        case "inriaSerif":
            .custom("InriaSerif-Bold", size: size * 1.04)
        default: // "rajdhani"
            .custom("Rajdhani-Bold", size: size * 1.08)
        }
    }

    private func soundStyleFont(family: String, weight: String, size: CGFloat) -> Font {
        let isBold = weight == "bold"
        switch family {
        case "mono":
            return .custom(isBold ? "IBMPlexMono-Bold" : "IBMPlexMono-ExtraLight", size: size)
        case "rounded":
            return .system(size: size, weight: isBold ? .bold : .thin, design: .rounded)
        case "inriaSerif":
            return .custom(isBold ? "InriaSerif-Bold" : "InriaSerif-Light", size: size * 1.04)
        default: // "rajdhani"
            return .custom(isBold ? "Rajdhani-Bold" : "Rajdhani-Light", size: size * 1.08)
        }
    }

    @ViewBuilder
    private func autoVolumeBadge(mode: String, tint: Color, muted: Color, large: Bool = false) -> some View {
        switch mode {
        case "night":
            Image(systemName: "moon.fill")
                .font(.system(size: large ? 17 : 13, weight: .semibold))
                .foregroundStyle(tint)
        case "auto":
            Circle()
                .fill(tint)
                .frame(width: large ? 12 : 9, height: large ? 12 : 9)
        default:
            EmptyView()
        }
    }

    private func eqLabel(bass: Int?, treble: Int?) -> String? {
        guard let bass, let treble, bass != 0 || treble != 0 else { return nil }
        let b = bass > 0 ? "+\(bass)" : "\(bass)"
        let t = treble > 0 ? "+\(treble)" : "\(treble)"
        return "B \(b) · T \(t)"
    }
}
