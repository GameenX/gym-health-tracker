import Foundation
import CoreBluetooth

/// Conecta cualquier sensor que use el perfil Bluetooth estándar de ritmo cardíaco
/// (bandas de pecho Polar, Garmin HRM, Wahoo, Coospo, brazaletes, y muchos relojes en modo "transmitir pulso").
final class BluetoothHeartRateMonitor: NSObject, ObservableObject {
    struct Device: Identifiable, Hashable {
        let id: UUID
        let name: String
        let rssi: Int
    }

    enum Status: Equatable {
        case idle, unavailable(String), scanning, connecting(String), connected(String)
    }

    @Published private(set) var status: Status = .idle
    @Published private(set) var devices: [Device] = []
    @Published private(set) var bpm: Int?
    @Published private(set) var lastUpdate: Date?

    /// Se llama con cada lectura nueva (en el hilo principal).
    var onReading: (@MainActor (Int, Date) -> Void)?

    private static let heartRateService = CBUUID(string: "180D")
    private static let measurementCharacteristic = CBUUID(string: "2A37")
    private static let savedKey = "lastHeartRatePeripheral"

    private var central: CBCentralManager?
    private var peripherals: [UUID: CBPeripheral] = [:]
    private var connected: CBPeripheral?
    private var wantsScan = false

    var isConnected: Bool {
        if case .connected = status { return true }
        return false
    }

    var connectedName: String? {
        if case .connected(let name) = status { return name }
        return nil
    }

    var hasSavedDevice: Bool { UserDefaults.standard.string(forKey: Self.savedKey) != nil }

    /// Crea el gestor de Bluetooth (pide permiso la primera vez).
    private func ensureCentral() {
        if central == nil {
            central = CBCentralManager(delegate: self, queue: .main)
        }
    }

    func startScan() {
        wantsScan = true
        ensureCentral()
        guard let central, central.state == .poweredOn else { return }
        devices = []
        status = .scanning
        central.scanForPeripherals(withServices: [Self.heartRateService], options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        // También muestra sensores ya conectados al sistema.
        for p in central.retrieveConnectedPeripherals(withServices: [Self.heartRateService]) {
            peripherals[p.identifier] = p
            addDevice(Device(id: p.identifier, name: p.name ?? "Sensor de pulso", rssi: -40))
        }
    }

    func stopScan() {
        wantsScan = false
        central?.stopScan()
        if status == .scanning { status = .idle }
    }

    func connect(_ device: Device) {
        guard let central, let p = peripherals[device.id] else { return }
        central.stopScan()
        wantsScan = false
        status = .connecting(device.name)
        p.delegate = self
        central.connect(p)
    }

    /// Reconecta al último sensor usado, si lo hay.
    func reconnectSaved() {
        ensureCentral()
        guard let central, central.state == .poweredOn, !isConnected,
              let idText = UserDefaults.standard.string(forKey: Self.savedKey),
              let id = UUID(uuidString: idText),
              let p = central.retrievePeripherals(withIdentifiers: [id]).first else { return }
        peripherals[id] = p
        p.delegate = self
        status = .connecting(p.name ?? "Sensor de pulso")
        central.connect(p)
    }

    func disconnect(forget: Bool = false) {
        if let connected { central?.cancelPeripheralConnection(connected) }
        connected = nil
        bpm = nil
        status = .idle
        if forget { UserDefaults.standard.removeObject(forKey: Self.savedKey) }
    }

    private func addDevice(_ d: Device) {
        if let i = devices.firstIndex(where: { $0.id == d.id }) {
            devices[i] = d
        } else {
            devices.append(d)
        }
        devices.sort { $0.rssi > $1.rssi }
    }

    /// Decodifica la característica 0x2A37 (Heart Rate Measurement).
    static func parse(_ data: Data) -> Int? {
        let bytes = [UInt8](data)
        guard bytes.count >= 2 else { return nil }
        let is16Bit = bytes[0] & 0x01 != 0
        if is16Bit {
            guard bytes.count >= 3 else { return nil }
            return Int(UInt16(bytes[1]) | (UInt16(bytes[2]) << 8))
        }
        return Int(bytes[1])
    }
}

extension BluetoothHeartRateMonitor: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            if wantsScan { startScan() } else { reconnectSaved() }
        case .unauthorized:
            status = .unavailable("Sin permiso de Bluetooth. Activalo en Ajustes › Gym Health.")
        case .poweredOff:
            status = .unavailable("El Bluetooth está apagado.")
        case .unsupported:
            status = .unavailable("Este dispositivo no tiene Bluetooth LE.")
        default:
            break
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        peripherals[peripheral.identifier] = peripheral
        let name = peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? "Sensor de pulso"
        addDevice(Device(id: peripheral.identifier, name: name, rssi: RSSI.intValue))
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connected = peripheral
        UserDefaults.standard.set(peripheral.identifier.uuidString, forKey: Self.savedKey)
        status = .connected(peripheral.name ?? "Sensor de pulso")
        peripheral.discoverServices([Self.heartRateService])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        status = .unavailable("No se pudo conectar: \(error?.localizedDescription ?? "probá de nuevo").")
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard peripheral.identifier == connected?.identifier else { return }
        bpm = nil
        if error != nil {
            // Se cortó solo (te alejaste o se apagó): intenta reconectar.
            status = .connecting(peripheral.name ?? "Sensor de pulso")
            central.connect(peripheral)
        } else {
            connected = nil
            status = .idle
        }
    }
}

extension BluetoothHeartRateMonitor: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for s in peripheral.services ?? [] where s.uuid == Self.heartRateService {
            peripheral.discoverCharacteristics([Self.measurementCharacteristic], for: s)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for c in service.characteristics ?? [] where c.uuid == Self.measurementCharacteristic {
            peripheral.setNotifyValue(true, for: c)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value, let value = Self.parse(data), value > 0 else { return }
        let now = Date()
        bpm = value
        lastUpdate = now
        let callback = onReading
        MainActor.assumeIsolated { callback?(value, now) }
    }
}
