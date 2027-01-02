import Foundation
import SwiftUI

struct SoundbarDevice: Identifiable, Codable, Equatable {
    let id: UUID
    let model: String
    var alias: String?

    var name: String { alias ?? model }
    var shortID: String { String(id.uuidString.suffix(8)) }
}

struct DeviceStore {
    var defaults = UserDefaults.standard
    private let devicesKey = "tone.devices"
    private let selectionKey = "tone.lastDevice"

    func load() -> [SoundbarDevice] {
        guard let data = defaults.data(forKey: devicesKey) else { return [] }
        return (try? JSONDecoder().decode([SoundbarDevice].self, from: data)) ?? []
    }

    func save(_ devices: [SoundbarDevice]) {
        defaults.set(try? JSONEncoder().encode(devices), forKey: devicesKey)
    }

    var selection: UUID? {
        get { defaults.string(forKey: selectionKey).flatMap(UUID.init(uuidString:)) }
        nonmutating set { defaults.set(newValue?.uuidString, forKey: selectionKey) }
    }
}

enum ConnectionState: Equatable {
    case starting, scanning, connecting, subscribing, ready, reconnecting
    case bluetoothOff, unauthorized, unsupported

    var title: LocalizedStringKey {
        switch self {
        case .starting: "Starting Bluetooth"
        case .scanning: "Searching nearby"
        case .connecting: "Connecting"
        case .subscribing: "Setting up connection"
        case .ready: "Connected"
        case .reconnecting: "Reconnecting"
        case .bluetoothOff: "Bluetooth is off"
        case .unauthorized: "Bluetooth access denied"
        case .unsupported: "Bluetooth unavailable"
        }
    }
}

protocol SoundbarTransport: AnyObject {
    var onConnection: ((ConnectionState) -> Void)? { get set }
    var onDiscovery: ((UUID, String) -> Void)? { get set }
    var onPacket: (([UInt8]) -> Void)? { get set }
    var onWrite: ((Bool) -> Void)? { get set }
    func select(_ id: UUID?)
    func scanNearby(_ enabled: Bool)
    func write(_ bytes: [UInt8])
    func recover()
}

final class SoundbarViewModel: ObservableObject {
    @Published private(set) var connection: ConnectionState = .starting
    @Published private(set) var state = SoundbarState()
    @Published private(set) var devices: [SoundbarDevice]
    @Published private(set) var nearby: [SoundbarDevice] = []
    @Published private(set) var selection: UUID?
    @Published private(set) var requestedMode: ListeningMode?
    @Published private(set) var busy = false
    @Published private(set) var initialSyncDone = false
    @Published private(set) var showSavedChoices = false
    @Published private(set) var reachableSavedIDs: Set<UUID> = []
    @Published private(set) var issue: LocalizedStringKey?
    @Published private(set) var trace: [String] = []
    private(set) var packetLog = ""
    @Published var debugEnabled = ProcessInfo.processInfo.arguments.contains("-ToneBLELog") {
        didSet { if !debugEnabled {
            trace.removeAll()
            packetLog = ""
        } }
    }

    private let transport: SoundbarTransport
    private let store: DeviceStore?
    private var queue: [Operation] = []
    private var active: Operation?
    private var acknowledged = false
    private var statusCode: UInt16?
    private var timeout: DispatchWorkItem?
    private var audioSilenceReset: DispatchWorkItem?
    private var autoSwitchWorkItem: DispatchWorkItem?
    private var fallbackWorkItem: DispatchWorkItem?
    private var allowAutoSwitch = true
    private var appliedNightScheduleThisSession = false
    private var styleMemories: [String: StyleMemory] = [:]
    private let styleMemoryKey = "tone.styleMemory"

    private struct StyleMemory: Codable, Equatable {
        var surround: UInt16?
        var dialogue: UInt16?
        var bass: Int?
        var treble: Int?
    }

    private struct Operation {
        let feature: PhilipsProtocol.Feature?
        let toneQuery: PhilipsProtocol.ToneQuery?
        let audioQuery: PhilipsProtocol.AudioQuery?

        init(feature: PhilipsProtocol.Feature, expected: UInt16? = nil) {
            self.feature = feature
            self.expected = expected
            toneQuery = nil
            audioQuery = nil
        }

        init(toneQuery: PhilipsProtocol.ToneQuery, expected: UInt16? = nil) {
            self.expected = expected
            self.toneQuery = toneQuery
            feature = nil
            audioQuery = nil
        }

        init(audioQuery: PhilipsProtocol.AudioQuery) {
            self.audioQuery = audioQuery
            feature = nil
            toneQuery = nil
            expected = nil
        }

        var expected: UInt16?
        var readback = false

        var packet: Packet {
            if let audioQuery { return audioQuery.packet }
            if let toneQuery {
                if let expected, !readback {
                    return Packet(main: 2, sub: 1, command: toneQuery.rawValue + 0x10,
                                  code: 0, data: expected)
                }
                return toneQuery.packet
            }
            guard let feature else { preconditionFailure("Missing query") }
            if !readback, let expected {
                if feature == .source, let input = SoundbarInput(rawValue: expected) {
                    return input.selectionPacket
                }
                return Packet(main: feature.query.main, sub: feature.rawValue, command: feature == .profile ? 0x13 : 0x11,
                              code: expected, data: 0)
            }
            return feature.query
        }
    }

    var currentDevice: SoundbarDevice? {
        devices.first(where: { $0.id == selection })
    }

    init(transport: SoundbarTransport, store: DeviceStore? = nil, demo: UUID? = nil) {
        self.transport = transport
        self.store = store
        devices = store?.load() ?? []
        selection = store?.selection ?? demo
        if let store, let data = store.defaults.data(forKey: styleMemoryKey),
           let loaded = try? JSONDecoder().decode([String: StyleMemory].self, from: data) {
            styleMemories = loaded
        }
        if let demo {
            devices = [SoundbarDevice(id: demo, model: "Philips TAB5109", alias: "Living Room")]
        }
        transport.onConnection = { [weak self] in self?.changeConnection($0) }
        transport.onDiscovery = { [weak self] in self?.discover($0, name: $1) }
        transport.onPacket = { [weak self] in self?.receive($0) }
        transport.onWrite = { [weak self] in self?.writeCompleted($0) }
        transport.select(selection)
        scheduleConnectionFallback()
    }

    func scanNearby(_ enabled: Bool) {
        if enabled { nearby.removeAll() }
        transport.scanNearby(enabled)
    }

    func select(_ device: SoundbarDevice) {
        allowAutoSwitch = false
        performSelect(device)
    }

    private func performSelect(_ device: SoundbarDevice) {
        if !devices.contains(where: { $0.id == device.id }) {
            devices.append(device)
            store?.save(devices)
        }
        let changed = selection != device.id
        guard changed || connection != .ready else { return }
        selection = device.id
        store?.selection = device.id
        issue = nil
        showSavedChoices = false
        transport.select(device.id)
        scheduleConnectionFallback()
    }

    func rename(_ id: UUID, to value: String) {
        guard let index = devices.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        devices[index].alias = trimmed.isEmpty ? nil : trimmed
        store?.save(devices)
    }

    func setMode(_ mode: ListeningMode) {
        guard connection == .ready, !busy, state.listeningMode != mode else { return }
        issue = nil
        requestedMode = mode
        queue.append(Operation(feature: .listeningMode, expected: mode.rawValue))
        advance()
    }

    func setDialogue(enabled: Bool) {
        let target: UInt16 = enabled ? 2 : 1
        guard connection == .ready, !busy,
              state.dialogueCode == (enabled ? 1 : 2) else { return }
        issue = nil
        rememberCurrentStyle(dialogue: target)
        queue.append(Operation(feature: .dialogue, expected: target))
        advance()
    }

    // Keep the thumb at the requested step until the readback completes.
    func displayedLevel(for query: PhilipsProtocol.ToneQuery) -> Int? {
        if active?.toneQuery == query, let target = active?.expected {
            return Int(target) - 6
        }
        return query == .bass ? state.bass : state.treble
    }

    func setTone(_ query: PhilipsProtocol.ToneQuery, level: Int) {
        guard connection == .ready, !busy, (-5...5).contains(level),
              let current = query == .bass ? state.bass : state.treble,
              level != current else { return }
        issue = nil
        if query == .bass {
            rememberCurrentStyle(bass: level)
        } else {
            rememberCurrentStyle(treble: level)
        }
        queue.append(Operation(toneQuery: query, expected: UInt16(level + 6)))
        advance()
    }

    func selectInput(_ input: SoundbarInput) {
        guard connection == .ready, !busy, state.sourceCode != input.rawValue else { return }
        issue = nil
        queue.append(Operation(feature: .source, expected: input.rawValue))
        advance()
    }

    func setLED(enabled: Bool) {
        guard connection == .ready, !busy, state.ledCode == (enabled ? 1 : 2) else { return }
        issue = nil
        queue.append(Operation(feature: .led, expected: enabled ? 2 : 1))
        advance()
    }

    func setSurround(_ mode: SurroundMode) {
        guard connection == .ready, !busy, let current = state.surround, current != mode else { return }
        issue = nil
        rememberCurrentStyle(surround: mode.rawValue)
        queue.append(Operation(feature: .surround, expected: mode.rawValue))
        advance()
    }

    func setProfile(_ profile: SoundProfile) {
        guard connection == .ready, !busy, let current = state.profile, current != profile else { return }
        issue = nil
        snapshotStyleIfMissing(current)
        queue.append(Operation(feature: .profile, expected: profile.rawValue))
        if let memory = memoryFor(profile) {
            if let surround = memory.surround, state.surround?.rawValue != surround {
                queue.append(Operation(feature: .surround, expected: surround))
            }
            if let dialogue = memory.dialogue, state.dialogueCode != dialogue {
                queue.append(Operation(feature: .dialogue, expected: dialogue))
            }
            if let bass = memory.bass, (-5...5).contains(bass), state.bass != bass {
                queue.append(Operation(toneQuery: .bass, expected: UInt16(bass + 6)))
            }
            if let treble = memory.treble, (-5...5).contains(treble), state.treble != treble {
                queue.append(Operation(toneQuery: .treble, expected: UInt16(treble + 6)))
            }
        }
        advance()
    }

    private func styleMemoryKey(for profile: SoundProfile) -> String? {
        guard let id = selection else { return nil }
        return "\(id.uuidString):\(profile.rawValue)"
    }

    private func memoryFor(_ profile: SoundProfile) -> StyleMemory? {
        guard store != nil, let key = styleMemoryKey(for: profile) else { return nil }
        return styleMemories[key]
    }

    private func snapshotStyleIfMissing(_ profile: SoundProfile) {
        guard store != nil, let key = styleMemoryKey(for: profile), styleMemories[key] == nil else { return }
        let snapshot = StyleMemory(
            surround: state.surround?.rawValue,
            dialogue: state.dialogueCode,
            bass: state.bass,
            treble: state.treble
        )
        guard snapshot.surround != nil || snapshot.dialogue != nil
                || snapshot.bass != nil || snapshot.treble != nil else { return }
        styleMemories[key] = snapshot
        persistStyleMemories()
    }

    private func rememberCurrentStyle(
        surround: UInt16? = nil,
        dialogue: UInt16? = nil,
        bass: Int? = nil,
        treble: Int? = nil
    ) {
        guard store != nil, let profile = state.profile, let key = styleMemoryKey(for: profile) else { return }
        var memory = styleMemories[key] ?? StyleMemory(
            surround: state.surround?.rawValue,
            dialogue: state.dialogueCode,
            bass: state.bass,
            treble: state.treble
        )
        if let surround { memory.surround = surround }
        if let dialogue { memory.dialogue = dialogue }
        if let bass { memory.bass = bass }
        if let treble { memory.treble = treble }
        styleMemories[key] = memory
        persistStyleMemories()
    }

    private func persistStyleMemories() {
        guard let store, let data = try? JSONEncoder().encode(styleMemories) else { return }
        store.defaults.set(data, forKey: styleMemoryKey)
    }

    func querySourceAndLight() {
        guard connection == .ready, debugEnabled, !busy else { return }
        issue = nil
        queue = [Operation(feature: .source), Operation(feature: .led)]
        advance()
    }

    func refresh() {
        guard connection == .ready, !busy else { return }
        issue = nil
        queue = PhilipsProtocol.Feature.allCases.map { Operation(feature: $0) }
        queue += PhilipsProtocol.ToneQuery.allCases.map { Operation(toneQuery: $0) }
        queue += PhilipsProtocol.AudioQuery.allCases.map { Operation(audioQuery: $0) }
        advance()
    }

    private func discover(_ id: UUID, name: String) {
        if !nearby.contains(where: { $0.id == id }) {
            nearby.append(SoundbarDevice(id: id, model: name, alias: nil))
        }
        if devices.contains(where: { $0.id == id }) {
            let inserted = reachableSavedIDs.insert(id).inserted
            if inserted && connection != .ready {
                if reachableSavedIDs.count >= 2 {
                    autoSwitchWorkItem?.cancel()
                    autoSwitchWorkItem = nil
                    showSavedChoices = true
                } else if allowAutoSwitch && id != selection && autoSwitchWorkItem == nil {
                    scheduleAutoSwitch()
                }
            }
        }
    }

    private func scheduleConnectionFallback() {
        fallbackWorkItem?.cancel()
        fallbackWorkItem = nil
        autoSwitchWorkItem?.cancel()
        autoSwitchWorkItem = nil

        guard selection != nil, connection != .ready,
              ![.bluetoothOff, .unauthorized, .unsupported].contains(connection) else { return }

        if allowAutoSwitch && devices.count > 1 {
            scheduleAutoSwitch()
        }

        let fallback = DispatchWorkItem { [weak self] in
            guard let self, self.connection != .ready, self.selection != nil else { return }
            self.showSavedChoices = true
        }
        fallbackWorkItem = fallback
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5, execute: fallback)
    }

    private func scheduleAutoSwitch() {
        autoSwitchWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.allowAutoSwitch, self.connection != .ready else { return }
            let others = self.reachableSavedIDs.filter { $0 != self.selection }
            if !self.reachableSavedIDs.contains(where: { $0 == self.selection }),
               others.count == 1,
               let targetID = others.first,
               let target = self.devices.first(where: { $0.id == targetID }) {
                self.allowAutoSwitch = false
                self.performSelect(target)
            } else if self.reachableSavedIDs.count >= 2 {
                self.showSavedChoices = true
            }
        }
        autoSwitchWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2, execute: work)
    }

    func applyNightScheduleIfNeeded(force: Bool = false) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: "tone.nightSchedule.enabled"),
              connection == .ready, !busy else { return }
        if !force && appliedNightScheduleThisSession { return }

        let startMinutes = defaults.object(forKey: "tone.nightSchedule.start") as? Int ?? (22 * 60)
        let endMinutes = defaults.object(forKey: "tone.nightSchedule.end") as? Int ?? (7 * 60)
        let comps = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let nowMinutes = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)

        let inWindow: Bool
        if startMinutes <= endMinutes {
            inWindow = nowMinutes >= startMinutes && nowMinutes < endMinutes
        } else {
            inWindow = nowMinutes >= startMinutes || nowMinutes < endMinutes
        }

        if inWindow, let current = state.listeningMode, current != .night {
            appliedNightScheduleThisSession = true
            setMode(.night)
        }
    }

    private func changeConnection(_ newState: ConnectionState) {
        guard newState != connection else { return }
        connection = newState
        if newState == .ready {
            autoSwitchWorkItem?.cancel()
            autoSwitchWorkItem = nil
            fallbackWorkItem?.cancel()
            fallbackWorkItem = nil
            showSavedChoices = false
            reachableSavedIDs.removeAll()
            allowAutoSwitch = true
            initialSyncDone = false
            refresh()
        } else {
            timeout?.cancel()
            audioSilenceReset?.cancel()
            audioSilenceReset = nil
            queue.removeAll()
            active = nil
            busy = false
            initialSyncDone = false
            appliedNightScheduleThisSession = false
            requestedMode = nil
            state = SoundbarState()
            let bluetoothUnavailable = [.bluetoothOff, .unauthorized, .unsupported].contains(newState)
            Task { @MainActor in
                LiveActivityManager.handleDisconnect(immediate: bluetoothUnavailable)
            }
            if bluetoothUnavailable {
                autoSwitchWorkItem?.cancel()
                fallbackWorkItem?.cancel()
                showSavedChoices = false
            } else if !showSavedChoices && fallbackWorkItem == nil {
                scheduleConnectionFallback()
            }
        }
    }

    private func advance() {
        active = queue.isEmpty ? nil : queue.removeFirst()
        busy = active != nil
        guard let active else {
            if connection == .ready && !initialSyncDone {
                initialSyncDone = true
                applyNightScheduleIfNeeded()
            }
            return
        }
        acknowledged = false
        statusCode = nil
        let bytes = PacketEncoder.encode(active.packet)
        log("TX", bytes)
        let deadline = DispatchWorkItem { [weak self] in self?.timedOut() }
        timeout = deadline
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: deadline)
        transport.write(bytes)
    }

    private func receive(_ bytes: [UInt8]) {
        log("RX", bytes)
        guard connection == .ready, let packet = try? PacketDecoder.decode(bytes) else { return }
        if state.receiveTone(packet) {
            if let query = active?.toneQuery, packet.command == query.responseCommand {
                statusCode = packet.data
                finishIfConfirmed()
            }
            return
        }
        if packet.main == 1, packet.sub == 5, packet.code == 0,
           packet.command == 0x21 || packet.command == 0x51 || packet.command == 0x22 || packet.command == 0x52 {
            let isSilence = (packet.command == 0x21 || packet.command == 0x51) && packet.data == 0
            if isSilence {
                if state.audioCodec == nil {
                    state.audioCodec = .none
                } else if state.audioCodec != .none {
                    audioSilenceReset?.cancel()
                    let reset = DispatchWorkItem { [weak self] in
                        self?.state.audioCodec = .none
                        self?.audioSilenceReset = nil
                    }
                    audioSilenceReset = reset
                    DispatchQueue.main.asyncAfter(deadline: .now() + 6.0, execute: reset)
                }
            } else {
                audioSilenceReset?.cancel()
                audioSilenceReset = nil
                _ = state.receiveAudioFormat(packet)
            }
            if let query = active?.audioQuery, packet.command == query.responseCommand {
                statusCode = packet.data
                finishIfConfirmed()
            }
            return
        }
        guard let feature = PhilipsProtocol.status(packet) else { return }
        switch feature {
        case .listeningMode: state.listeningMode = ListeningMode(rawValue: packet.code)
        case .dialogue: state.dialogueCode = packet.code
        case .source:
            state.sourceCode = packet.code
            guard packet.command == 0x52 else { return }
        case .led:
            state.ledCode = packet.code
            guard packet.command == 0x51 else { return }
        case .surround:
            state.surround = SurroundMode(rawValue: packet.code)
            guard packet.command == 0x51 else { return }
        case .profile:
            state.profileCode = packet.code
            guard packet.command == 0x53, active?.feature == .profile else { return }
        }
        guard active?.feature == feature else { return }
        statusCode = packet.code
        finishIfConfirmed()
    }

    private func writeCompleted(_ success: Bool) {
        guard active != nil else { return }
        guard success else {
            if active?.toneQuery != nil || active?.feature == .profile { queue.removeAll() }
            issue = "Bluetooth write failed"
            finish()
            return
        }
        if var operation = active, operation.toneQuery != nil || operation.feature == .profile || operation.feature == .surround || operation.feature == .led || operation.feature == .source,
           operation.expected != nil, !operation.readback {
            timeout?.cancel()
            operation.readback = true
            queue.insert(operation, at: 0)
            advance()
            return
        }
        acknowledged = true
        finishIfConfirmed()
    }

    private func finishIfConfirmed() {
        guard acknowledged, let active, let statusCode else { return }
        if let expected = active.expected, statusCode != expected {
            guard active.readback else { return }
            if active.toneQuery != nil || active.feature == .profile { queue.removeAll() }
            issue = "Soundbar reported a different setting"
        }
        finish()
    }

    private func timedOut() {
        guard var operation = active else { return }
        guard acknowledged else {
            issue = "Bluetooth write timed out"
            transport.recover()
            return
        }
        if operation.expected != nil, !operation.readback {
            operation.readback = true
            queue.insert(operation, at: 0)
            advance()
        } else {
            if operation.expected != nil {
                switch operation.feature {
                case nil:
                    queue.removeAll()
                    if operation.toneQuery == .bass { state.bass = nil }
                    else { state.treble = nil }
                case .listeningMode: state.listeningMode = nil
                case .dialogue: state.dialogueCode = nil
                case .source: state.sourceCode = nil
                case .led: state.ledCode = nil
                case .surround: state.surround = nil
                case .profile: state.profileCode = nil
                }
                issue = "Soundbar did not confirm the change"
            }
            finish()
        }
    }

    private func finish() {
        timeout?.cancel()
        if active?.expected != nil { requestedMode = nil }
        advance()
    }

    private func log(_ direction: String, _ bytes: [UInt8]) {
        guard debugEnabled else { return }
        let hex = bytes.map { String(format: "%02X", Int($0)) }.joined(separator: " ")
        let line = direction + "  " + hex
        packetLog += Date().ISO8601Format(.iso8601(timeZone: .gmt, includingFractionalSeconds: true)) + "  " + line + "\n"
        trace.append(line)
        if trace.count > 150 { trace.removeFirst() }
    }
}
