import XCTest
import UIKit
@testable import Tone

final class PacketTests: XCTestCase {
    @MainActor
    func testPlexMonoFacesAreRegistered() {
        for face in ["Regular", "Medium", "SemiBold", "Bold"] {
            let name = "IBMPlexMono-" + face
            XCTAssertEqual(UIFont(name: name, size: 17)?.fontName, name)
        }
    }

    // Shared golden vectors in PROTOCOL.md, in the same order.
    private let vectors: [(UInt8, UInt8, UInt16, String)] = [
        (7, 0x11, 1, "55AA0800010711010000006D71"),
        (7, 0x11, 2, "55AA0800010711020000008D50"),
        (7, 0x11, 4, "55AA080001071104000000CD0E"),
        (7, 0x01, 0, "55AA0800010701000000004CA3"),
        (7, 0x21, 1, "55AA0800010721010000006E60"),
        (7, 0x21, 2, "55AA0800010721020000008E3F"),
        (7, 0x21, 4, "55AA080001072104000000CEFD"),
        (6, 0x11, 1, "55AA080001061101000000657A"),
        (6, 0x11, 2, "55AA0800010611020000008559"),
        (6, 0x01, 0, "55AA08000106010000000044AC"),
        (6, 0x21, 1, "55AA0800010621010000006669"),
        (6, 0x21, 2, "55AA0800010621020000008648")
    ]

    func testEncodingAndDecodingGoldenVectors() throws {
        for (sub, command, code, hex) in vectors {
            let packet = Packet(main: 1, sub: sub, command: command, code: code, data: 0)
            XCTAssertEqual(PacketEncoder.encode(packet), bytes(hex), hex)
            XCTAssertEqual(try PacketDecoder.decode(bytes(hex)), packet, hex)
        }
    }

    func testRoundTripWithFullWidthFields() throws {
        let packet = Packet(main: 0xFA, sub: 0xFF, command: 0xB7, code: 0x80F0, data: 0xC0FF)
        let encoded = PacketEncoder.encode(packet)
        XCTAssertEqual(Array(encoded[7...10]), [0xF0, 0x80, 0xFF, 0xC0])
        XCTAssertEqual(try PacketDecoder.decode(encoded), packet)
    }

    func testMalformedFrames() {
        let valid = bytes(vectors[0].3)
        var wrongHeader = valid
        wrongHeader[0] = 0
        var wrongLength = valid
        wrongLength[2] = 7
        for input in [[], Array(valid.dropLast()), valid + [0], wrongHeader, wrongLength] {
            assertFailure(input, .framing)
        }
    }

    func testBothChecksumsAreRequired() {
        var input = bytes(vectors[0].3)
        input[11] &+= 1
        input[12] &-= 1
        assertFailure(input, .bsdChecksum)

        input = bytes(vectors[0].3)
        input[12] ^= 1
        assertFailure(input, .packetChecksum)
    }

    func testProductCommands() throws {
        XCTAssertEqual(PacketEncoder.encode(PhilipsProtocol.setMode(.off)), bytes(vectors[0].3))
        XCTAssertEqual(PacketEncoder.encode(PhilipsProtocol.setMode(.auto)), bytes(vectors[1].3))
        XCTAssertEqual(PacketEncoder.encode(PhilipsProtocol.setMode(.night)), bytes(vectors[2].3))
        XCTAssertEqual(PacketEncoder.encode(PhilipsProtocol.Feature.listeningMode.query), bytes(vectors[3].3))
        XCTAssertEqual(PacketEncoder.encode(PhilipsProtocol.Feature.dialogue.query), bytes(vectors[9].3))
        XCTAssertNil(PhilipsProtocol.status(PhilipsProtocol.setMode(.off)))
        XCTAssertEqual(PhilipsProtocol.status(try PacketDecoder.decode(bytes(vectors[4].3))), .listeningMode)
        let synthetic = Packet(main: 1, sub: 6, command: 0x51, code: 2, data: 0)
        XCTAssertEqual(PhilipsProtocol.status(synthetic), .dialogue)
    }

    private func assertFailure(_ input: [UInt8], _ failure: PacketDecoder.Failure,
                               file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertThrowsError(try PacketDecoder.decode(input), file: file, line: line) {
            XCTAssertEqual($0 as? PacketDecoder.Failure, failure, file: file, line: line)
        }
    }

    func testToneQueriesFromDeviceLog() throws {
        var state = SoundbarState()
        XCTAssertEqual(PacketEncoder.encode(PhilipsProtocol.ToneQuery.bass.packet), bytes("55AA08000201010000000020D4"))
        XCTAssertEqual(PacketEncoder.encode(PhilipsProtocol.ToneQuery.treble.packet), bytes("55AA08000201020000000030C3"))
        XCTAssertTrue(state.receiveTone(try PacketDecoder.decode(bytes("55AA080002015100000100A5FE"))))
        XCTAssertEqual(state.bass, -5)
        XCTAssertNil(state.treble)
        XCTAssertTrue(state.receiveTone(try PacketDecoder.decode(bytes("55AA0800020152000006003865"))))
        XCTAssertEqual(state.treble, 0)
        XCTAssertEqual(state.bass, -5)
    }

    @MainActor
    func testToneRoundTrip() async throws {
        let model = SimulatedSoundbar.model()
        model.debugEnabled = true
        for _ in 0..<70 {
            if !model.busy && model.state.treble != nil { break }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        let initial = model.state
        XCTAssertEqual(initial.bass, -5)
        XCTAssertEqual(initial.treble, 0)
        model.setTone(.bass, level: -6)
        model.setTone(.treble, level: 6)
        XCTAssertFalse(model.busy)
        for (query, target) in [(PhilipsProtocol.ToneQuery.bass, -4), (.bass, -5), (.treble, 1), (.treble, 0)] {
            model.setTone(query, level: target)
            XCTAssertEqual(model.displayedLevel(for: query), target)
            XCTAssertTrue(model.busy)
            for _ in 0..<40 {
                if !model.busy { break }
                try await Task.sleep(nanoseconds: 50_000_000)
            }
            XCTAssertEqual(query == .bass ? model.state.bass : model.state.treble, target)
        }
        XCTAssertFalse(model.busy)
        XCTAssertNil(model.issue)
        XCTAssertEqual(model.state, initial)
        XCTAssertEqual(model.trace.filter { $0.hasPrefix("TX") }.count, 18)
        XCTAssertEqual(model.state.sourceCode, 2)
        for input in [SoundbarInput.optical, .hdmi] {
            model.selectInput(input)
            for _ in 0..<40 {
                if !model.busy { break }
                try await Task.sleep(nanoseconds: 50_000_000)
            }
            XCTAssertEqual(model.state.sourceCode, input.rawValue)
            XCTAssertNil(model.issue)
        }
        XCTAssertEqual(model.state.ledCode, 2)
        for enabled in [false, true] {
            model.setLED(enabled: enabled)
            for _ in 0..<40 {
                if !model.busy { break }
                try await Task.sleep(nanoseconds: 50_000_000)
            }
            XCTAssertEqual(model.state.ledCode, enabled ? 2 : 1)
            XCTAssertNil(model.issue)
        }
        XCTAssertEqual(model.state.surround, .virtualX)
        for target in [SurroundMode.off, .virtualX] {
            model.setSurround(target)
            for _ in 0..<40 {
                if !model.busy { break }
                try await Task.sleep(nanoseconds: 50_000_000)
            }
            XCTAssertEqual(model.state.surround, target)
            XCTAssertNil(model.issue)
        }
    }

    func testEQReadback() throws {
        XCTAssertEqual(PacketEncoder.encode(PhilipsProtocol.Feature.profile.query), bytes("55AA0800010103000000003CB7"))
        for (frame, profile) in [("55AA0800010153010000005151", SoundProfile.music),
                                 ("55AA0800010153020000007130", .voice)] {
            let packet = try PacketDecoder.decode(bytes(frame))
            XCTAssertEqual(PhilipsProtocol.status(packet), .profile)
            XCTAssertEqual(SoundProfile(rawValue: packet.code), profile)
        }
    }

    func testEqualizerNotifications() throws {
        for (frame, profile) in [("55AA0800010123020000007E53", SoundProfile.voice),
                              ("55AA080001012340000000266D", .stadium),
                              ("55AA080001012304000000BE11", .movie),
                              ("55AA0800010123010000005E74", .music)] {
            let packet = try PacketDecoder.decode(bytes(frame))
            XCTAssertEqual(PhilipsProtocol.status(packet), .profile)
            XCTAssertEqual(SoundProfile(rawValue: packet.code), profile)
        }
        XCTAssertNil(PhilipsProtocol.status(Packet(main: 1, sub: 1, command: 0x21, code: 1, data: 0)))
    }

    func testSourceAndLightNotifications() throws {
        let light = try PacketDecoder.decode(bytes("55AA0800040521010000006A63"))
        XCTAssertEqual(PhilipsProtocol.status(light), .led)
        XCTAssertEqual(light.code, 1)
        let source = try PacketDecoder.decode(bytes("55AA0800070122000400004783"))
        XCTAssertEqual(PhilipsProtocol.status(source), .source)
        XCTAssertEqual(source.code, 0x0400)
        XCTAssertNil(PhilipsProtocol.status(Packet(main: 1, sub: 5, command: 0x21, code: 0, data: 0)))
    }

    func testSourceAndLEDQueries() throws {
        for (feature, tx, rx) in [(PhilipsProtocol.Feature.source, "55AA08000701020000000044AA", "55AA0800070152020000008913"),
                                  (.led, "55AA08000405010000000048A6", "55AA0800040551020000008D0F")] {
            XCTAssertEqual(PacketEncoder.encode(feature.query), bytes(tx))
            let response = try PacketDecoder.decode(bytes(rx))
            XCTAssertEqual(PhilipsProtocol.status(response), feature)
            XCTAssertEqual(response.code, 2)
        }
    }

    func testSurroundQuery() throws {
        XCTAssertEqual(PacketEncoder.encode(PhilipsProtocol.Feature.surround.query),
                       bytes("55AA08000203010000000030C2"))
        let response = try PacketDecoder.decode(bytes("55AA080002035100020000B5EB"))
        XCTAssertEqual(PhilipsProtocol.status(response), .surround)
        XCTAssertEqual(SurroundMode(rawValue: response.code), .virtualX)
    }

    func testSurroundRemoteFrames() throws {
        for (frame, value) in [("55AA080002032110000000348E", SurroundMode.off),
                               ("55AA080002032100020000B21E", .virtualX)] {
            let packet = try PacketDecoder.decode(bytes(frame))
            XCTAssertEqual(PhilipsProtocol.status(packet), .surround)
            XCTAssertEqual(SurroundMode(rawValue: packet.code), value)
        }
        XCTAssertNil(PhilipsProtocol.status(Packet(main: 1, sub: 3, command: 0x21, code: 16, data: 0)))
    }

    func testProfileOrder() {
        var current = SoundProfile.music
        for profile in [SoundProfile.voice, .stadium, .movie, .music] {
            XCTAssertEqual(current.next, profile)
            XCTAssertEqual(profile.previous, current)
            current = profile
        }
        XCTAssertNil(SoundProfile(rawValue: 3))
    }

    func testModeCarousel() {
        XCTAssertEqual(ListeningMode.night.next, .off)
        XCTAssertEqual(ListeningMode.off.next, .auto)
        XCTAssertEqual(ListeningMode.auto.next, .night)
        for mode in ListeningMode.allCases {
            XCTAssertEqual(mode.previous.next, mode)
        }
    }

    func testRemoteToneLevels() throws {
        var state = SoundbarState()
        for (frame, bass, treble) in [
            ("55AA08000201210000020023AF", -4, nil as Int?),
            ("55AA080002012100000100A231", -5, nil),
            ("55AA080002012200000700B517", -5, 1),
            ("55AA0800020122000006003598", -5, 0)
        ] {
            XCTAssertTrue(state.receiveTone(try PacketDecoder.decode(bytes(frame))))
            XCTAssertEqual(state.bass, bass)
            XCTAssertEqual(state.treble, treble)
        }
        XCTAssertFalse(state.receiveTone(try PacketDecoder.decode(bytes("55AA080001022200000300B719"))))
        for value: UInt16 in [0, 12] {
            XCTAssertFalse(state.receiveTone(Packet(main: 2, sub: 1, command: 0x21, code: 0, data: value)))
        }
        XCTAssertEqual(state.bass, -5)
    }

    func testAudioFormatNotifications() throws {
        var state = SoundbarState()
        XCTAssertTrue(state.receiveAudioFormat(try PacketDecoder.decode(bytes("55AA0800010522000002004F7F"))))
        XCTAssertTrue(state.receiveAudioFormat(try PacketDecoder.decode(bytes("55AA080001052100007300F767"))))
        XCTAssertEqual(state.audioCodec, .pcm)
        XCTAssertEqual(state.audioFormatLabel, "PCM 2.0")

        XCTAssertTrue(state.receiveAudioFormat(try PacketDecoder.decode(bytes("55AA080001052200000501D1F9"))))
        XCTAssertTrue(state.receiveAudioFormat(try PacketDecoder.decode(bytes("55AA08000105210000720077E8"))))
        XCTAssertEqual(state.audioCodec, .dolbyDigital)
        XCTAssertEqual(state.audioFormatLabel, "Dolby Digital 5.1")

        XCTAssertTrue(state.receiveAudioFormat(try PacketDecoder.decode(bytes("55AA0800010521000000003E93"))))
        XCTAssertEqual(state.audioCodec, AudioCodec.none)
        XCTAssertNil(state.audioFormatLabel)
    }

    private func bytes(_ hex: String) -> [UInt8] {
        let characters = Array(hex)
        return stride(from: 0, to: characters.count, by: 2).map {
            UInt8(String(characters[$0...$0 + 1]), radix: 16)!
        }
    }
}
