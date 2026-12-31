enum SoundProfile: UInt16, CaseIterable {
    case music = 0x01, voice = 0x02, stadium = 0x40, movie = 0x04

    var next: Self {
        switch self {
        case .music: .voice
        case .voice: .stadium
        case .stadium: .movie
        case .movie: .music
        }
    }

    var previous: Self { next.next.next }
}

enum ListeningMode: UInt16, CaseIterable {
    case off = 1, auto = 2, night = 4

    var next: ListeningMode {
        switch self {
        case .off: .auto
        case .auto: .night
        case .night: .off
        }
    }

    var previous: ListeningMode { next.next }
}

enum SoundbarInput: UInt16, CaseIterable {
    case hdmi = 0x02, bluetooth = 0x08, leAudio = 0x0400
    case optical = 0x10, usb = 0x20, audioIn = 0x40

    var name: String {
        switch self {
        case .hdmi: "HDMI ARC"
        case .bluetooth: "Bluetooth"
        case .leAudio: "LE Audio (Bluetooth)"
        case .optical: "Optical"
        case .usb: "USB Direct"
        case .audioIn: "Audio In"
        }
    }

    var selectionPacket: Packet {
        Packet(main: 7, sub: 1, command: 0x12, code: rawValue, data: 0)
    }
}

enum SurroundMode: UInt16 {
    case off = 0x0010
    case virtualX = 0x0200
}

enum AudioCodec: Equatable {
    case none
    case pcm
    case dolbyDigital
    case unknown(UInt16)

    init(rawValue: UInt16) {
        switch rawValue {
        case 0x0000: self = .none
        case 0x0072: self = .dolbyDigital
        case 0x0073: self = .pcm
        default: self = .unknown(rawValue)
        }
    }

    var rawValue: UInt16 {
        switch self {
        case .none: 0x0000
        case .dolbyDigital: 0x0072
        case .pcm: 0x0073
        case .unknown(let code): code
        }
    }

    var label: String? {
        switch self {
        case .none: nil
        case .pcm: "PCM"
        case .dolbyDigital: "Dolby Digital"
        case .unknown(let code): String(format: "0x%04X", Int(code))
        }
    }
}

struct SoundbarState: Equatable {
    var sourceCode: UInt16?
    var ledCode: UInt16?
    var surround: SurroundMode?
    var listeningMode: ListeningMode?
    var dialogueCode: UInt16?
    var profileCode: UInt16?
    var profile: SoundProfile? { profileCode.flatMap(SoundProfile.init(rawValue:)) }
    var bass: Int?
    var treble: Int?
    var audioCodec: AudioCodec?
    var audioChannels: UInt16?

    var audioFormatLabel: String? {
        guard let codec = audioCodec?.label else { return nil }
        if let channels = audioChannels {
            let main = channels & 0xFF
            let lfe = channels >> 8
            if main > 0 {
                return "\(codec) \(main).\(lfe)"
            }
        }
        return codec
    }

    mutating func receiveTone(_ packet: Packet) -> Bool {
        guard packet.main == 2, packet.sub == 1, packet.code == 0,
              (1...11).contains(packet.data) else { return false }
        let level = Int(packet.data) - 6
        switch packet.command {
        case 0x21, 0x51: bass = level
        case 0x22, 0x52: treble = level
        default: return false
        }
        return true
    }

    mutating func receiveAudioFormat(_ packet: Packet) -> Bool {
        guard packet.main == 1, packet.sub == 5, packet.code == 0 else { return false }
        switch packet.command {
        case 0x21, 0x51: audioCodec = AudioCodec(rawValue: packet.data)
        case 0x22, 0x52: audioChannels = packet.data
        default: return false
        }
        return true
    }
}

enum PhilipsProtocol {
    enum ToneQuery: UInt8, CaseIterable {
        case bass = 1, treble = 2

        var packet: Packet {
            Packet(main: 2, sub: 1, command: rawValue, code: 0, data: 0)
        }

        var responseCommand: UInt8 { rawValue + 0x50 }
    }

    enum AudioQuery: UInt8, CaseIterable {
        case codec = 1, channels = 2

        var packet: Packet {
            Packet(main: 1, sub: 5, command: rawValue, code: 0, data: 0)
        }

        var responseCommand: UInt8 { rawValue + 0x50 }
    }

    static let advertisingName = "Philips TAB5109-LE"
    static let service = "80727376-7380-8365-8665-658568737983"
    static let characteristic = "80727376-7380-8365-8665-667669658073"

    enum Feature: UInt8, CaseIterable {
        case source = 0x71
        case led = 5
        case surround = 3
        case listeningMode = 7
        case dialogue = 6
        case profile = 1

        var query: Packet {
            if self == .source { return Packet(main: 7, sub: 1, command: 2, code: 0, data: 0) }
            if self == .led { return Packet(main: 4, sub: 5, command: 1, code: 0, data: 0) }
            return Packet(main: self == .surround ? 2 : 1, sub: rawValue, command: self == .profile ? 3 : 1, code: 0, data: 0)
        }
    }

    static func setMode(_ mode: ListeningMode) -> Packet {
        Packet(main: 1, sub: Feature.listeningMode.rawValue, command: 0x11,
               code: mode.rawValue, data: 0)
    }

    static func status(_ packet: Packet) -> Feature? {
        if packet.main == 1, packet.sub == 1, packet.data == 0,
           packet.command == 0x23 || packet.command == 0x53 {
            return .profile
        }
        if packet.main == 7, packet.sub == 1, packet.data == 0,
           packet.command == 0x22 || packet.command == 0x52 { return .source }
        guard let feature = Feature(rawValue: packet.sub), feature != .profile, feature != .source,
              packet.main == feature.query.main, packet.command == 0x21 || packet.command == 0x51,
              packet.data == 0 else { return nil }
        return feature
    }
}
