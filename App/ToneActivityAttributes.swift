#if canImport(ActivityKit)
import ActivityKit
import Foundation

struct ToneActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var soundStyle: String
        var autoVolumeMode: String
        var source: String
        var audioFormat: String?
        var bass: Int?
        var treble: Int?
        var typographyFamily: String = "rajdhani"
        var soundStyleWeight: String = "light"
    }

    var soundbarName: String
}
#endif
