// The undocumented calls of macOS (a few undocumented drawing properties are named where they are used). A missing call must not crash the app: it degrades.
import AppKit
import ApplicationServices

private let skylight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
private let services = dlopen("/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices", RTLD_NOW)
private func sym<T>(_ n: String, _ t: T.Type) -> T? { (dlsym(skylight, n) ?? dlsym(services, n)).map { unsafeBitCast($0, to: t) } }

enum Sys {
    private struct PSN { var hi: UInt32 = 0, lo: UInt32 = 0 }
    private static let slFront = sym("_SLPSSetFrontProcessWithOptions", (@convention(c) (UnsafeMutableRawPointer, UInt32, UInt32) -> Int32).self)
    private static let slPost = sym("SLPSPostEventRecordTo", (@convention(c) (UnsafeMutableRawPointer, UnsafeMutablePointer<UInt8>) -> Int32).self)
    private static let psnOf = sym("GetProcessForPID", (@convention(c) (pid_t, UnsafeMutableRawPointer) -> Int32).self)
    private static let axWindow = sym("_AXUIElementGetWindow", (@convention(c) (AXUIElement, UnsafeMutablePointer<UInt32>) -> AXError).self)
    private static let connection = sym("CGSMainConnectionID", (@convention(c) () -> Int32).self)?() ?? 0
    private static let spacesOf = sym("CGSCopySpacesForWindows", (@convention(c) (Int32, Int32, CFArray) -> Unmanaged<CFArray>?).self)
    private static let displays = sym("CGSCopyManagedDisplaySpaces", (@convention(c) (Int32) -> Unmanaged<CFArray>?).self)
    private static let onSpaces = sym("CGSCopyWindowsWithOptionsAndTags", (@convention(c) (Int32, UInt32, CFArray, UInt32, UnsafeMutablePointer<UInt64>, UnsafeMutablePointer<UInt64>) -> Unmanaged<CFArray>?).self)
    private static let compose = sym("CGWindowListCreateImageFromArray", (@convention(c) (CGRect, CFArray, UInt32) -> Unmanaged<CGImage>?).self)
    private static let shoot = sym("CGSHWCaptureWindowList", (@convention(c) (Int32, UnsafePointer<UInt32>, Int32, UInt32) -> Unmanaged<CFArray>?).self)

    /// Puts one exact window in front, also across desktops. What macOS has answered, 0 being yes: for the trace.
    @discardableResult static func front(_ pid: pid_t, _ wid: UInt32) -> Int32 {
        guard let psnOf, let slFront, let slPost else { NSRunningApplication(processIdentifier: pid)?.activate(); return -1 }
        var p = PSN(); let found = psnOf(pid, &p); guard found == 0 else { return found }; let code = slFront(&p, wid, 0x200)
        var b = [UInt8](repeating: 0, count: 0xf8); b[4] = 0xf8; b[0x3a] = 0x10
        withUnsafeBytes(of: wid) { for i in 0..<4 { b[0x3c + i] = $0[i] } }
        for i in 0x20..<0x30 { b[i] = 0xff }
        b[8] = 1; let down = slPost(&p, &b); b[8] = 2; let up = slPost(&p, &b); return code != 0 ? code : down != 0 ? down : up
    }

    /// Brings the whole app with all its windows, as a click in the Dock does. It needs no Accessibility; the window used last there comes first.
    static func whole(_ pid: pid_t) { guard let psnOf, let slFront else { return }; var p = PSN(); if psnOf(pid, &p) == 0 { _ = slFront(&p, 0, 0x100) } }

    private static let property = sym("CGSSetConnectionProperty", (@convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32).self)
    /// Lets the hand appear over a slider although another app is in front; without the call the pointer stays an arrow.
    static func cursorFromBehind() { _ = property?(connection, connection, "SetsCursorInBackground" as CFString, kCFBooleanTrue) }

    static func windowID(_ e: AXUIElement) -> UInt32? { var id: UInt32 = 0; return axWindow?(e, &id) == .success && id != 0 ? id : nil }

    /// Desktops visible right now, one per display.
    static func currentSpaces() -> Set<Int> {
        let d = displays?(connection)?.takeRetainedValue() as? [[String: Any]] ?? []
        return Set(d.compactMap { ($0["Current Space"] as? [String: Any])?["id64"] as? Int })
    }
    /// Desktops of a window. Empty for the many service windows that are on none.
    static func spaces(_ wid: UInt32) -> [Int] { spacesOf?(connection, 7, [wid] as CFArray)?.takeRetainedValue() as? [Int] ?? [] }

    /// The windows that really stand on these desktops: without background tabs and other service ones. Nil: macOS did not answer.
    static func standing(on spaces: [Int]) -> Set<UInt32>? { var a: UInt64 = 0, b: UInt64 = 0; return (onSpaces?(connection, 0, spaces as CFArray, 2, &a, &b)?.takeRetainedValue() as? [UInt32]).map(Set.init) }
    static func allSpaces() -> [Int] { (displays?(connection)?.takeRetainedValue() as? [[String: Any]] ?? []).flatMap { ($0["Spaces"] as? [[String: Any]] ?? []).compactMap { $0["id64"] as? Int } } }

    /// Picture of one window, also when it is covered or on another desktop. Stays in memory. Needs Screen Recording for other apps.
    static func picture(_ wid: UInt32, sharp: Bool = false) -> CGImage? {   // sharp: every pixel of the display
        var id = wid
        if let i = (shoot?(connection, &id, 1, 1 << 11 | (sharp ? 1 << 8 : 1 << 9))?.takeRetainedValue() as? [CGImage])?.first { return i }   // ignore clipping, one pixel per point
        var ids: [UnsafeRawPointer?] = [UnsafeRawPointer(bitPattern: UInt(wid))]                                          // the older way: without the permission it still gives our own windows
        return CFArrayCreate(nil, &ids, 1, nil).flatMap { compose?(.null, $0, sharp ? 1 : 1 | 1 << 4)?.takeRetainedValue() }
    }

    struct Raw { let id: UInt32, pid: pid_t, layer: Int, frame: CGRect, shown: Bool, name: String }
    /// First the windows on the screen, front to back, then all the others. The full list of macOS comes in no useful order: only the list of the screen is front to back
    /// (seen in the log of 2026-12-25, 05:42: a Finder window lying below stood first, and every quick press went to the same window).
    static func windows() -> [Raw] {
        let screen = windows(onScreen: true), ids = Set(screen.map(\.id))
        return screen + windows(onScreen: false).filter { !ids.contains($0.id) }.map { Raw(id: $0.id, pid: $0.pid, layer: $0.layer, frame: $0.frame, shown: false, name: $0.name) }
    }
    static func windows(onScreen: Bool) -> [Raw] {
        let o: CGWindowListOption = onScreen ? [.optionOnScreenOnly, .excludeDesktopElements] : [.optionAll, .excludeDesktopElements]
        return (CGWindowListCopyWindowInfo(o, kCGNullWindowID) as? [[CFString: Any]] ?? []).compactMap { w in
            guard let id = w[kCGWindowNumber] as? UInt32, let pid = w[kCGWindowOwnerPID] as? pid_t, let b = w[kCGWindowBounds], let f = CGRect(dictionaryRepresentation: b as! CFDictionary), f.width >= 100, f.height >= 100 else { return nil }
            return Raw(id: id, pid: pid, layer: w[kCGWindowLayer] as? Int ?? 0, frame: f, shown: w[kCGWindowIsOnscreen] as? Bool ?? false, name: w[kCGWindowName] as? String ?? "")
        }
    }
    static func visible(_ f: CGRect) -> Bool { var n: UInt32 = 0; return CGGetDisplaysWithRect(f, 0, nil, &n) == .success && n > 0 }   // menu bar programs park helper windows outside the screen
    /// The ordinary window in front of all others.
    static func top() -> UInt32? { front()?.id }
    static func front(in screen: [Raw] = windows(onScreen: true)) -> Raw? { screen.first { $0.layer == 0 && $0.pid != getpid() && visible($0.frame) } }

    static func resident() -> (rss: Double, footprint: Double) {   // megabytes
        var i = task_vm_info_data_t(), n = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let ok = withUnsafeMutablePointer(to: &i) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &n) } }
        return ok == KERN_SUCCESS ? (Double(i.resident_size) / 1_048_576, Double(i.phys_footprint) / 1_048_576) : (0, 0)
    }
}
