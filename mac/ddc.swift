// 极简 DDC/CI 工具（Apple Silicon），通过私有 IOAVService API 读写显示器 VCP。
// 用法: ddc get <vcp>        例: ddc get 0x60
//       ddc set <vcp> <值>   例: ddc set 0x60 0x1b
import Foundation
import IOKit

@_silgen_name("IOAVServiceCreateWithService")
func IOAVServiceCreateWithService(_ allocator: CFAllocator?, _ service: io_service_t) -> Unmanaged<CFTypeRef>?
@_silgen_name("IOAVServiceReadI2C")
func IOAVServiceReadI2C(_ s: CFTypeRef, _ chip: UInt32, _ offset: UInt32, _ buf: UnsafeMutableRawPointer, _ len: UInt32) -> IOReturn
@_silgen_name("IOAVServiceWriteI2C")
func IOAVServiceWriteI2C(_ s: CFTypeRef, _ chip: UInt32, _ addr: UInt32, _ buf: UnsafeMutableRawPointer, _ len: UInt32) -> IOReturn

func fail(_ msg: String) -> Never { FileHandle.standardError.write((msg + "\n").data(using: .utf8)!); exit(1) }

func externalAVService() -> CFTypeRef? {
    var iter: io_iterator_t = 0
    guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("DCPAVServiceProxy"), &iter) == KERN_SUCCESS else { return nil }
    defer { IOObjectRelease(iter) }
    while case let svc = IOIteratorNext(iter), svc != 0 {
        defer { IOObjectRelease(svc) }
        let loc = IORegistryEntryCreateCFProperty(svc, "Location" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? String
        if loc == "External", let av = IOAVServiceCreateWithService(kCFAllocatorDefault, svc)?.takeRetainedValue() { return av }
    }
    return nil
}

func write(_ av: CFTypeRef, _ payload: [UInt8]) -> IOReturn {
    var data = payload
    data.append(payload.reduce(0x6E ^ 0x51) { $0 ^ $1 })  // DDC 校验和
    return IOAVServiceWriteI2C(av, 0x37, 0x51, &data, UInt32(data.count))
}

func parse(_ s: String) -> Int? { s.hasPrefix("0x") ? Int(s.dropFirst(2), radix: 16) : Int(s) }

let args = CommandLine.arguments
guard args.count >= 3, let vcp = parse(args[2]) else { fail("用法: ddc get <vcp> | ddc set <vcp> <值>") }
guard let av = externalAVService() else { fail("没找到外接显示器的 DDC 通道") }

switch args[1] {
case "get":
    var reply = [UInt8](repeating: 0, count: 12)
    for _ in 0..<3 {  // DDC 偶发丢包，重试几次
        _ = write(av, [0x82, 0x01, UInt8(vcp)])
        usleep(50_000)
        if IOAVServiceReadI2C(av, 0x37, 0x51, &reply, 12) == kIOReturnSuccess, reply[1] == 0x88, reply[4] == UInt8(vcp) { break }
    }
    guard reply[1] == 0x88, reply[4] == UInt8(vcp) else { fail("读取失败，原始返回: \(reply.map { String(format: "%02x", $0) }.joined(separator: " "))") }
    let cur = Int(reply[8]) << 8 | Int(reply[9]), max = Int(reply[6]) << 8 | Int(reply[7])
    print(String(format: "当前=%d (0x%02x)  最大=%d  原始: %@", cur, cur, max, reply.map { String(format: "%02x", $0) }.joined(separator: " ")))
case "set":
    guard args.count >= 4, let v = parse(args[3]) else { fail("缺少值") }
    let r = write(av, [0x84, 0x03, UInt8(vcp), UInt8(v >> 8), UInt8(v & 0xff)])
    print(r == kIOReturnSuccess ? "已发送" : "发送失败: \(r)")
default:
    fail("未知命令 \(args[1])")
}
