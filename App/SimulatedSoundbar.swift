import Foundation

final class SimulatedSoundbar: SoundbarTransport {
    let livingRoom = UUID(uuidString: "B504F7D2-E76E-49B0-B0F1-A00000110101")!
    private let bedroom = UUID(uuidString: "B504F7D2-E76E-49B0-B0F1-A00000110202")!
    private var selected: UUID?
    private var modes: [UUID: ListeningMode] = [:]
    private var dialogueCodes: [UUID: UInt16] = [:]
    private var levels: [UUID: [PhilipsProtocol.ToneQuery: UInt16]] = [:]
    private var inputs: [UUID: SoundbarInput] = [:]
    private var lights: [UUID: UInt16] = [:]
    private var surrounds: [UUID: SurroundMode] = [:]
    private var profiles: [UUID: SoundProfile] = [:]
    private var session = 0

    var onConnection: ((ConnectionState) -> Void)?
    var onDiscovery: ((UUID, String) -> Void)?
    var onPacket: (([UInt8]) -> Void)?
    var onWrite: ((Bool) -> Void)?

    func select(_ id: UUID?) {
        selected = id
        session += 1
        let attempt = session
        onConnection?(id == nil ? .scanning : .connecting)
        guard id != nil else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            guard let self, self.session == attempt else { return }
            self.onConnection?(.ready)
        }
    }

    func scanNearby(_ enabled: Bool) {
        guard enabled else { return }
        for id in [livingRoom, bedroom] { onDiscovery?(id, "Philips TAB5109") }
    }

    func recover() { select(selected) }

    func write(_ bytes: [UInt8]) {
        guard let selected, let packet = try? PacketDecoder.decode(bytes) else {
            onWrite?(false)
            return
        }
        if packet.main == 7, packet.sub == 1 {
            if packet.command == 0x12, let input = SoundbarInput(rawValue: packet.code) {
                inputs[selected] = input
            }
            respond(Packet(main: 7, sub: 1, command: packet.command == 2 ? 0x52 : 0x22,
                           code: (inputs[selected] ?? .hdmi).rawValue, data: 0))
            return
        }
        if packet.main == 4, packet.sub == 5 {
            if packet.command == 0x11, [1, 2].contains(packet.code) {
                lights[selected] = packet.code
            }
            respond(Packet(main: 4, sub: 5, command: packet.command == 1 ? 0x51 : 0x21,
                           code: lights[selected] ?? 2, data: 0))
            return
        }
        if packet.main == 2, packet.sub == 3 {
            if packet.command == 0x11, let mode = SurroundMode(rawValue: packet.code) {
                surrounds[selected] = mode
            }
            respond(Packet(main: 2, sub: 3, command: packet.command == 1 ? 0x51 : 0x21,
                           code: (surrounds[selected] ?? .virtualX).rawValue, data: 0))
            return
        }
        if packet.main == 2, packet.sub == 1, packet.code == 0,
           let query = PhilipsProtocol.ToneQuery(rawValue: packet.command & 0x0F) {
            if packet.command == query.rawValue + 0x10, (1...11).contains(packet.data) {
                levels[selected, default: [:]][query] = packet.data
            }
            let value = levels[selected]?[query] ?? (query == .bass ? 1 : 6)
            respond(Packet(main: 2, sub: 1, command: packet.command == query.rawValue ?
                           query.responseCommand : query.rawValue + 0x20, code: 0, data: value))
            return
        }
        if packet.main == 1, packet.sub == 5, packet.code == 0,
           let query = PhilipsProtocol.AudioQuery(rawValue: packet.command) {
            let value: UInt16 = query == .codec ? 0x0072 : 0x0105
            respond(Packet(main: 1, sub: 5, command: query.responseCommand, code: 0, data: value))
            return
        }
        guard packet.main == 1, let feature = PhilipsProtocol.Feature(rawValue: packet.sub) else {
            onWrite?(false)
            return
        }
        if feature == .profile {
            if packet.command == 0x13, let profile = SoundProfile(rawValue: packet.code) {
                profiles[selected] = profile
            }
            respond(Packet(main: 1, sub: 1, command: packet.command == 3 ? 0x53 : 0x23,
                           code: (profiles[selected] ?? .music).rawValue, data: 0))
            return
        }
        if feature == .listeningMode, packet.command == 0x11,
           let mode = ListeningMode(rawValue: packet.code) {
            modes[selected] = mode
        }
        if feature == .dialogue, packet.command == 0x11, [1, 2].contains(packet.code) {
            dialogueCodes[selected] = packet.code
        }
        let code = feature == .listeningMode ? (modes[selected] ?? .auto).rawValue : (dialogueCodes[selected] ?? 1)
        let response = Packet(main: 1, sub: packet.sub,
                              command: packet.command == 0x11 ? 0x21 : 0x51, code: code, data: 0)
        respond(response)
    }

    private func respond(_ response: Packet) {
        let attempt = session
        onWrite?(true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.17) { [weak self] in
            guard let self, self.session == attempt else { return }
            self.onPacket?(PacketEncoder.encode(response))
        }
    }

    static func model() -> SoundbarViewModel {
        let transport = SimulatedSoundbar()
        return SoundbarViewModel(transport: transport, demo: transport.livingRoom)
    }

    static func screenshotModel() -> SoundbarViewModel {
        let transport = SimulatedSoundbar()
        transport.modes[transport.livingRoom] = .night
        transport.profiles[transport.livingRoom] = .voice
        return SoundbarViewModel(transport: transport, demo: transport.livingRoom)
    }
}
