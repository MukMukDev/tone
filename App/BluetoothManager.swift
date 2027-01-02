#if canImport(CoreBluetooth)
import CoreBluetooth
import Foundation

final class BluetoothManager: NSObject, SoundbarTransport {
    var onConnection: ((ConnectionState) -> Void)?
    var onDiscovery: ((UUID, String) -> Void)?
    var onPacket: (([UInt8]) -> Void)?
    var onWrite: ((Bool) -> Void)?

    private let service = CBUUID(string: PhilipsProtocol.service)
    private let characteristic = CBUUID(string: PhilipsProtocol.characteristic)
    private var central: CBCentralManager!
    private var known: [UUID: CBPeripheral] = [:]
    private var selected: UUID?
    private var current: CBPeripheral?
    private var channel: CBCharacteristic?
    private var deadline: DispatchWorkItem?
    private var retry: DispatchWorkItem?
    private var retryDelay = 2.0
    private var wantsDiscovery = false
    private var closing = false

    override init() {
        super.init()
        central = CBCentralManager(
            delegate: self,
            queue: .main,
            options: [CBCentralManagerOptionRestoreIdentifierKey: "app.tone.central"]
        )
    }

    func select(_ id: UUID?) {
        selected = id
        retryDelay = 2
        retry?.cancel()
        retry = nil
        guard central.state == .poweredOn else { return }
        if let current, current.identifier != id {
            if current.state == .disconnected {
                self.current = nil
                self.channel = nil
                self.closing = false
                connectOrScan()
            } else {
                cancelCurrent(nextState: .connecting)
            }
        } else {
            connectOrScan()
        }
    }

    func scanNearby(_ enabled: Bool) {
        // The picker clears its results on entry. Restart to receive previously seen devices.
        if enabled && !wantsDiscovery && central.state == .poweredOn && central.isScanning {
            central.stopScan()
        }
        wantsDiscovery = enabled
        updateScan()
    }

    func write(_ bytes: [UInt8]) {
        guard !closing, let current, let channel, channel.isNotifying else {
            onWrite?(false)
            return
        }
        current.writeValue(Data(bytes), for: channel, type: .withResponse)
    }

    func recover() { cancelCurrent(nextState: .reconnecting) }

    private func updateScan() {
        guard central.state == .poweredOn else { return }
        let shouldScan = wantsDiscovery || channel == nil
        if shouldScan && !central.isScanning {
            // Some devices omit the service UUID from their advertisement.
            central.scanForPeripherals(withServices: nil)
        } else if !shouldScan && central.isScanning {
            central.stopScan()
        }
    }

    private func connectOrScan() {
        guard central.state == .poweredOn, current == nil, retry == nil else { return }
        guard let selected else {
            onConnection?(.scanning)
            updateScan()
            return
        }
        if let peripheral = known[selected] ?? central.retrievePeripherals(withIdentifiers: [selected]).first {
            connect(peripheral)
        } else {
            onConnection?(.reconnecting)
            updateScan()
        }
    }

    private func connect(_ peripheral: CBPeripheral) {
        current = peripheral
        closing = false
        peripheral.delegate = self
        onConnection?(.connecting)
        updateScan()
        let deadline = DispatchWorkItem { [weak self] in self?.recover() }
        self.deadline = deadline
        DispatchQueue.main.asyncAfter(deadline: .now() + 12, execute: deadline)
        central.connect(peripheral)
    }

    private func cancelCurrent(nextState: ConnectionState) {
        guard let current, !closing else { return }
        closing = true
        channel = nil
        deadline?.cancel()
        onConnection?(nextState)
        central.cancelPeripheralConnection(current)
    }

    private func lost(_ peripheral: CBPeripheral) {
        guard current === peripheral else { return }
        current = nil
        channel = nil
        closing = false
        deadline?.cancel()
        guard central.state == .poweredOn else { return }
        if selected != peripheral.identifier {
            connectOrScan()
            return
        }
        onConnection?(.reconnecting)
        updateScan()
        let attempt = DispatchWorkItem { [weak self] in
            self?.retry = nil
            self?.connectOrScan()
        }
        retry = attempt
        DispatchQueue.main.asyncAfter(deadline: .now() + retryDelay, execute: attempt)
        retryDelay = min(retryDelay * 2, 30)
    }
}

extension BluetoothManager: CBCentralManagerDelegate {
    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        guard let peripherals = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral],
              let peripheral = peripherals.first else {
            Task { @MainActor in LiveActivityManager.endAll() }
            return
        }
        known[peripheral.identifier] = peripheral
        if peripheral.state == .connected {
            selected = peripheral.identifier
            current = peripheral
            peripheral.delegate = self
        } else {
            Task { @MainActor in LiveActivityManager.endAll() }
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn {
            if let current, current.state == .connected, channel == nil {
                onConnection?(.subscribing)
                current.discoverServices([service])
                return
            }
            if let current, current.state != .connected {
                self.current = nil
                self.channel = nil
                self.closing = false
            }
            connectOrScan()
            return
        }
        deadline?.cancel()
        retry?.cancel()
        retry = nil
        current = nil
        channel = nil
        closing = false
        known.removeAll()
        switch central.state {
        case .poweredOff: onConnection?(.bluetoothOff)
        case .unauthorized: onConnection?(.unauthorized)
        case .unsupported: onConnection?(.unsupported)
        default: onConnection?(.starting)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name
        guard name == PhilipsProtocol.advertisingName || peripheral.identifier == selected else { return }
        known[peripheral.identifier] = peripheral
        onDiscovery?(peripheral.identifier, "Philips TAB5109")
        if peripheral.identifier == selected, current == nil, retry == nil { connect(peripheral) }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard current === peripheral, !closing else { return }
        onConnection?(.subscribing)
        peripheral.discoverServices([service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral,
                        error: Error?) { lost(peripheral) }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) { lost(peripheral) }
}

extension BluetoothManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard current === peripheral, !closing else { return }
        guard error == nil, let match = peripheral.services?.first(where: { $0.uuid == service }) else {
            recover()
            return
        }
        peripheral.discoverCharacteristics([characteristic], for: match)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService,
                    error: Error?) {
        guard current === peripheral, !closing, service.uuid == self.service else { return }
        guard error == nil,
              let match = service.characteristics?.first(where: { $0.uuid == characteristic }),
              match.properties.contains([.write, .notify]) else {
            recover()
            return
        }
        channel = match
        peripheral.setNotifyValue(true, for: match)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic,
                    error: Error?) {
        guard current === peripheral, !closing, channel === characteristic else { return }
        guard error == nil, characteristic.isNotifying else {
            recover()
            return
        }
        retryDelay = 2
        deadline?.cancel()
        onConnection?(.ready)
        updateScan()
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        guard current === peripheral, !closing, channel === characteristic,
              error == nil, let value = characteristic.value else { return }
        onPacket?(Array(value))
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        guard current === peripheral, !closing, channel === characteristic else { return }
        onWrite?(error == nil)
    }

    func peripheral(_ peripheral: CBPeripheral, didModifyServices invalidatedServices: [CBService]) {
        guard current === peripheral, invalidatedServices.contains(where: { $0.uuid == service }) else {
            return
        }
        recover()
    }
}
#endif
