import SwiftUI

enum Theme: String, CaseIterable {
    case system, paper, carbon, glass, duo

    var title: LocalizedStringKey {
        switch self {
        case .system: "System"
        case .paper: "Light"
        case .carbon: "Dark"
        case .glass: "Glass"
        case .duo: "Duo"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system, .duo: nil
        case .paper: .light
        case .carbon, .glass: .dark
        }
    }

    var isGlass: Bool { self == .glass }
    var isDuo: Bool { self == .duo }

    static var glassTokens: ThemeTokens {
        ThemeTokens(background: Color(red: 0.23, green: 0.21, blue: 0.34),
                    ink: Color.white,
                    wordmark: Color.white,
                    muted: Color.white.opacity(0.68),
                    sliderTrack: Color.white.opacity(0.5),
                    surface: Color.white.opacity(0.16),
                    surfaceSelected: Color.white.opacity(0.28),
                    panel: Color(red: 0.26, green: 0.22, blue: 0.36),
                    signal: Color.white,
                    lineOpacity: 0.32)
    }

    func tokens(for colorScheme: ColorScheme) -> ThemeTokens {
        if self == .glass {
            return ThemeTokens(background: Color(red: 0.23, green: 0.21, blue: 0.34),
                               ink: Color.white,
                               wordmark: Color.white,
                               muted: Color.white.opacity(0.68),
                               sliderTrack: Color.white.opacity(0.5),
                               surface: Color.white.opacity(0.16),
                               surfaceSelected: Color.white.opacity(0.28),
                               panel: Color(red: 0.26, green: 0.22, blue: 0.36),
                               signal: Color.white,
                               lineOpacity: 0.32)
        }
        let isDark = self == .carbon || ((self == .system || self == .duo) && colorScheme == .dark)
        if isDark {
            return ThemeTokens(background: Color(white: 16.0 / 255.0),
                               ink: Color(white: 0.88),
                               wordmark: Color(red: 1.0, green: 247.0 / 255.0, blue: 140.0 / 255.0),
                               muted: Color(white: 0.58),
                               sliderTrack: Color(white: 0.45),
                               surface: Color(white: 30.0 / 255.0),
                               surfaceSelected: Color(white: 52.0 / 255.0),
                               panel: Color(white: 24.0 / 255.0),
                               signal: Color(white: 0.85),
                               lineOpacity: 0.30)
        }
        return ThemeTokens(background: Color(red: 0.91, green: 0.91, blue: 0.90),
                           ink: Color(white: 0.055),
                           wordmark: Color(white: 0.055),
                           muted: Color(white: 0.36),
                           sliderTrack: Color(white: 0.35),
                           surface: Color.white,
                           surfaceSelected: Color(red: 0.85, green: 0.85, blue: 0.83),
                           panel: Color(red: 0.17, green: 0.21, blue: 0.17),
                           signal: Color(red: 0.76, green: 0.21, blue: 0.13),
                           lineOpacity: 0.55)
    }
}

struct ThemeTokens {
    let background: Color
    let ink: Color
    let wordmark: Color
    let muted: Color
    let sliderTrack: Color
    let surface: Color
    let surfaceSelected: Color
    let panel: Color
    let signal: Color
    let lineOpacity: Double

    var panelInk: Color { Color(red: 0.96, green: 0.96, blue: 0.89) }
    var line: Color { muted.opacity(lineOpacity) }
}

struct GlassBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
            let t = reduceMotion ? 0.0 : timeline.date.timeIntervalSinceReferenceDate * 0.18
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.29, green: 0.27, blue: 0.45),
                        Color(red: 0.40, green: 0.25, blue: 0.43),
                        Color(red: 0.27, green: 0.34, blue: 0.50)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [Color(red: 0.67, green: 0.28, blue: 0.50).opacity(0.75), .clear],
                    center: UnitPoint(x: 0.78 + 0.14 * sin(t), y: 0.22 + 0.10 * cos(t * 0.9)),
                    startRadius: 20,
                    endRadius: 340
                )

                RadialGradient(
                    colors: [Color(red: 0.36, green: 0.46, blue: 0.64).opacity(0.7), .clear],
                    center: UnitPoint(x: 0.18 + 0.12 * cos(t * 0.8), y: 0.38 + 0.12 * sin(t * 1.1)),
                    startRadius: 20,
                    endRadius: 360
                )

                RadialGradient(
                    colors: [Color(red: 0.62, green: 0.30, blue: 0.52).opacity(0.72), .clear],
                    center: UnitPoint(x: 0.28 + 0.15 * sin(t * 0.7 + 1.2), y: 0.72 + 0.10 * cos(t * 0.85)),
                    startRadius: 30,
                    endRadius: 360
                )

                RadialGradient(
                    colors: [Color(red: 0.40, green: 0.53, blue: 0.70).opacity(0.68), .clear],
                    center: UnitPoint(x: 0.82 + 0.10 * cos(t * 0.75 + 2.0), y: 0.82 + 0.12 * sin(t * 0.65)),
                    startRadius: 30,
                    endRadius: 380
                )
            }
        }
    }
}
