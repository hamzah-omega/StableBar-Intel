import CoreGraphics
import Foundation
import IOKit
import IOKit.i2c

/// An external display's I2C bus on an Intel Mac, through its framebuffer, as MonitorControl and ddcctl use it. Apple
/// silicon has no such framebuffers, so nothing is found there and `DDC` uses IOAVService instead.
final class IntelI2C {
    /// The display's I2C addresses for writing to it and for reading its reply, and the host's.
    private static let writeAddress: UInt32 = 0x6E
    private static let readAddress: UInt32 = 0x6F
    private static let host: UInt8 = 0x51
    /// DDC/CI gives a display 40 ms to answer. The header calls this absolute time, but Apple's IONDRVFramebuffer takes
    /// milliseconds, so nanoseconds here would stall the driver.
    private static let replyDelay: UInt64 = 40

    private let framebuffer: io_service_t
    private let replyType: IOOptionBits

    /// Takes over the reference to `framebuffer`, and releases it at the end.
    private init(framebuffer: io_service_t, replyType: IOOptionBits) {
        self.framebuffer = framebuffer
        self.replyType = replyType
    }

    deinit { IOObjectRelease(framebuffer) }

    /// Sends a DDC/CI command, which starts with the host's address on this bus.
    func send(_ packet: [UInt8]) -> Bool {
        var bytes = [Self.host] + packet
        return bytes.withUnsafeMutableBytes { buffer in
            var request = Self.request(sending: buffer)
            request.replyTransactionType = IOOptionBits(kIOI2CNoTransactionType)
            return perform(&request)
        }
    }

    /// Sends a DDC/CI command and reads a reply of `length` bytes, in one transaction. Nil when the display doesn't answer.
    func ask(_ packet: [UInt8], length: Int) -> [UInt8]? {
        var bytes = [Self.host] + packet
        var answer = [UInt8](repeating: 0, count: length)
        let answered = bytes.withUnsafeMutableBytes { buffer in
            answer.withUnsafeMutableBytes { reply in
                var request = Self.request(sending: buffer)
                request.minReplyDelay = Self.replyDelay
                request.replyAddress = Self.readAddress
                request.replySubAddress = Self.host
                request.replyTransactionType = replyType
                request.replyBuffer = vm_address_t(bitPattern: reply.baseAddress)
                request.replyBytes = UInt32(reply.count)
                return perform(&request)
            }
        }
        return answered ? answer : nil
    }

    private static func request(sending buffer: UnsafeMutableRawBufferPointer) -> IOI2CRequest {
        var request = IOI2CRequest()
        request.sendAddress = writeAddress
        request.sendTransactionType = IOOptionBits(kIOI2CSimpleTransactionType)
        request.sendBuffer = vm_address_t(bitPattern: buffer.baseAddress)
        request.sendBytes = UInt32(buffer.count)
        return request
    }

    /// Makes `request` on the first of the framebuffer's buses that takes it.
    private func perform(_ request: inout IOI2CRequest) -> Bool {
        for bus in 0..<Self.busCount(framebuffer) {
            var interface: io_service_t = 0
            guard IOFBCopyI2CInterfaceForBus(framebuffer, IOOptionBits(bus), &interface) == KERN_SUCCESS else { continue }
            defer { IOObjectRelease(interface) }
            var connection: IOI2CConnectRef?
            guard IOI2CInterfaceOpen(interface, 0, &connection) == KERN_SUCCESS else { continue }
            defer { IOI2CInterfaceClose(connection, 0) }
            if IOI2CSendRequest(connection, 0, &request) == KERN_SUCCESS, request.result == KERN_SUCCESS { return true }
        }
        return false
    }

    /// The external `displays`' buses. Blocking: it walks the framebuffers.
    static func buses(for displays: [CGDirectDisplayID]) -> [CGDirectDisplayID: IntelI2C] {
        guard let replyType = supportedReplyType() else { return [:] }
        var claimed: Set<UInt64> = []
        var buses: [CGDirectDisplayID: IntelI2C] = [:]
        for display in displays where CGDisplayIsBuiltin(display) == 0 {
            guard let framebuffer = Self.framebuffer(of: display, besides: claimed) else { continue }
            claimed.insert(entryID(framebuffer))
            buses[display] = IntelI2C(framebuffer: framebuffer, replyType: replyType)
        }
        return buses
    }

    /// How this Mac's graphics driver reads replies: as DDC/CI ones when it can. Nil without any I2C bus.
    private static func supportedReplyType() -> IOOptionBits? {
        var interfaces: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceNameMatching("IOFramebufferI2CInterface"), &interfaces) == KERN_SUCCESS
        else { return nil }
        defer { IOObjectRelease(interfaces) }
        while case let interface = IOIteratorNext(interfaces), interface != 0 {
            defer { IOObjectRelease(interface) }
            guard let types = IORegistryEntryCreateCFProperty(interface, "IOI2CTransactionTypes" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? UInt64 else { continue }
            for type in [kIOI2CDDCciReplyTransactionType, kIOI2CSimpleTransactionType] where types & (1 << UInt64(type)) != 0 {
                return IOOptionBits(type)
            }
        }
        return nil
    }

    /// The framebuffer that drives `display`, with a reference: the one the window server names, or else the first
    /// unclaimed one whose display has the same maker, model and serial number.
    private static func framebuffer(of display: CGDirectDisplayID, besides claimed: Set<UInt64>) -> io_service_t? {
        var named: io_service_t = 0
        PrivateAPI.serviceForDisplayNumber?(display, &named)
        if named != 0 {
            if busCount(named) > 0 { return named }
            IOObjectRelease(named)
        }
        var framebuffers: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOFramebuffer"), &framebuffers) == KERN_SUCCESS
        else { return nil }
        defer { IOObjectRelease(framebuffers) }
        while case let framebuffer = IOIteratorNext(framebuffers), framebuffer != 0 {
            if !claimed.contains(entryID(framebuffer)), busCount(framebuffer) > 0,
               let info = IODisplayCreateInfoDictionary(framebuffer, IOOptionBits(kIODisplayOnlyPreferredName))?
                   .takeRetainedValue() as? [String: Any],
               number(info["DisplayVendorID"]) == CGDisplayVendorNumber(display),
               number(info["DisplayProductID"]) == CGDisplayModelNumber(display),
               number(info["DisplaySerialNumber"]) == CGDisplaySerialNumber(display) {
                return framebuffer
            }
            IOObjectRelease(framebuffer)
        }
        return nil
    }

    /// The registry can hold a display's numbers signed, and leaves out a serial number that's missing.
    private static func number(_ value: Any?) -> UInt32 {
        (value as? NSNumber).map { UInt32(truncatingIfNeeded: $0.int64Value) } ?? 0
    }

    private static func busCount(_ framebuffer: io_service_t) -> UInt32 {
        var count: IOItemCount = 0
        return IOFBGetI2CInterfaceCount(framebuffer, &count) == KERN_SUCCESS ? count : 0
    }

    private static func entryID(_ entry: io_service_t) -> UInt64 {
        var id: UInt64 = 0
        IORegistryEntryGetRegistryEntryID(entry, &id)
        return id
    }
}
