import Foundation
import IOKit.hid

struct Reading {
    let name: String
    var percent: Int? = nil
    var charging = false
    var detail: String
    var compact: String { percent.map { "\($0)%" + (charging ? "ϟ" : "") } ?? "—" }
}

func decode(_ bytes: [UInt8]) -> (Int, Bool)? {
    guard bytes.count >= 8, [0x10, 0x11].contains(bytes[0]), bytes[4] <= 100, bytes[6] <= 4 else { return nil }
    return (Int(bytes[4]), bytes[6] == 1 || bytes[6] == 2)
}

func readMouse() -> Reading {
    var value = Reading(name: "G PRO X Superlight 2", detail: "Receptor desconectado")
    for device in devices(vendor: 0x046d, page: 0xff00) {
        guard (IOHIDDeviceGetProperty(device, kIOHIDProductIDKey as CFString) as? Int) == 0xc547 else { continue }
        value.detail = "Sem resposta · mova o mouse e atualize"
        guard let link = HIDLink(device) else { value.detail = "Sem acesso ao receptor"; continue }
        // HID++ Root.GetFeature(0x1004), then UnifiedBattery.GetStatus.
        for slot: UInt8 in [1, 0xff] {
            guard let feature = link.request([0x10, slot, 0, 0x0a, 0x10, 4, 0], id: 0x10, match: {
                $0.count >= 7 && $0[1] == slot && $0[2] == 0 && $0[3] == 0x0a
            }), feature[4] != 0 else { continue }
            let index = feature[4]
            guard let response = link.request([0x10, slot, index, 0x1a, 0, 0, 0], id: 0x10, match: {
                $0.count >= 8 && $0[1] == slot && $0[2] == index && $0[3] == 0x1a
            }), let status = decode(response) else { continue }
            value.percent = status.0
            value.charging = status.1
            value.detail = status.1 ? "Carregando · LIGHTSPEED" : "Conectado · LIGHTSPEED"
            return value
        }
    }
    return value
}

func decodeBluetoothKeychron(_ output: String) -> Reading? {
    let pattern = #"(?m)^[ \t]*-Keychron K17 Max[ \t]+\(id=\d+\)[ \t]+(\d{1,3})%"#
    guard let match = output.range(of: pattern, options: .regularExpression),
          let digits = output[match].dropLast().split(whereSeparator: { $0.isWhitespace }).last,
          let percent = Int(digits), (0...100).contains(percent) else { return nil }
    return Reading(name: "Keychron K17 Max", percent: percent, detail: "Conectado · Bluetooth")
}

func readBluetoothKeychron() -> Reading? {
    let task = Process()
    let pipe = Pipe()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
    task.arguments = ["-g", "accps"]
    task.standardOutput = pipe
    do { try task.run() } catch { return nil }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    task.waitUntilExit()
    guard task.terminationStatus == 0 else { return nil }
    return decodeBluetoothKeychron(String(decoding: data, as: UTF8.self))
}

func readPeripherals() -> [Reading] {
    var values = [readMouse()]
    if let keyboard = readBluetoothKeychron() { values.append(keyboard) }
    return values
}
