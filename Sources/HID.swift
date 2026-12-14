import Foundation
import IOKit.hid

final class HIDLink {
    let device: IOHIDDevice
    let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 1024)
    var reports: [[UInt8]] = []
    init?(_ device: IOHIDDevice) {
        self.device = device
        guard IOHIDDeviceOpen(device, 0) == kIOReturnSuccess else { return nil }
        IOHIDDeviceRegisterInputReportCallback(device, buffer, 1024, { context, _, _, _, _, bytes, count in
            guard let context else { return }
            let link = Unmanaged<HIDLink>.fromOpaque(context).takeUnretainedValue()
            link.reports.append(Array(UnsafeBufferPointer(start: bytes, count: count)))
        }, Unmanaged.passUnretained(self).toOpaque())
        IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
    }
    deinit {
        IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDDeviceClose(device, 0)
        buffer.deallocate()
    }
    func request(_ bytes: [UInt8], id: Int, match: ([UInt8]) -> Bool) -> [UInt8]? {
        reports.removeAll()
        let result = bytes.withUnsafeBufferPointer { IOHIDDeviceSetReport(device, kIOHIDReportTypeOutput, id, $0.baseAddress!, bytes.count) }
        guard result == kIOReturnSuccess else { return nil }
        let deadline = Date().addingTimeInterval(0.8)
        while Date() < deadline {
            CFRunLoopRunInMode(.defaultMode, 0.02, false)
            if let response = reports.first(where: match) { return response }
        }
        return nil
    }
}

func devices(vendor: Int, page: Int) -> [IOHIDDevice] {
    let manager = IOHIDManagerCreate(kCFAllocatorDefault, 0)
    IOHIDManagerSetDeviceMatching(manager, [kIOHIDVendorIDKey: vendor, kIOHIDPrimaryUsagePageKey: page] as CFDictionary)
    return (IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>).map(Array.init) ?? []
}

func probe() {
    for device in devices(vendor: 0x46d, page: 0xff00) {
        guard let link = HIDLink(device) else { print("Logitech open denied"); continue }
        for slot: UInt8 in [1, 0xff] {
            let query: [UInt8] = [0x10, slot, 0, 0x0a, 0x10, 0x04, 0]
            if let r = link.request(query, id: 0x10, match: { $0.count >= 7 && $0[1] == slot && $0[2] == 0 && $0[3] == 0x0a }) {
                print("Logitech feature", r)
                if r[4] != 0 {
                    let b = link.request([0x10, slot, r[4], 0x1a, 0, 0, 0], id: 0x10, match: { $0.count >= 7 && $0[1] == slot && $0[2] == r[4] && $0[3] == 0x1a })
                    print("Logitech battery", b as Any)
                }
            }
        }
    }
}
