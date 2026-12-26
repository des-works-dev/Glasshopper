// The menu of the sign in the menu bar, drawn by us as separate pieces of glass, like the windows and the settings of the grid.
// It takes the keyboard without bringing the app to the front, so the window the user works in stays where it is.
import AppKit
import Carbon.HIToolbox
import SwiftUI

enum Entry: Equatable { case all, own, icon, button, tune, allow, quit
    var name: String { switch self { case .all: "All Windows"; case .own: "App Windows"; case .icon: "Menu Bar Icon"; case .button: "Show Hint"; case .tune: "Settings"; case .allow: "Allow Access…"; case .quit: "Quit Glasshopper" } }
}

/// The signs to choose from for the menu bar: the grasshopper is ours, the others are SF Symbols, fitted by eye to one weight. The icon of the app file is part of its signature and stays.
enum Mark: String, CaseIterable { case hopper, leaf, tiles, windows, stack
    var name: String { switch self { case .hopper: "Grasshopper"; case .leaf: "Leaf"; case .tiles: "Tiles"; case .windows: "Windows"; case .stack: "Stack" } }
    private var symbol: (name: String, part: CGFloat)? { switch self { case .hopper: nil; case .leaf: ("leaf.fill", 0.76); case .tiles: ("rectangle.3.group.fill", 0.72); case .windows: ("rectangle.on.rectangle.angled.fill", 0.72); case .stack: ("square.stack.3d.up.fill", 0.76) } }
    func image(_ size: CGFloat) -> NSImage {
        // as in the signs of macOS one small part is a little quieter, never more. Drawn into a picture, because a template keeps only how strong each spot is
        let quiet = NSColor.black.withAlphaComponent(Kit.second)
        if let symbol, let i = NSImage(systemSymbolName: symbol.name, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: size * symbol.part, weight: Kit.signs).applying(.init(paletteColors: self == .windows ? [.black, quiet] : [.black]))) {
            let t = NSImage(size: i.size, flipped: false) { r in i.draw(in: r)
                if self == .stack { let v = NSBezierPath(); for (n, q) in [(0.0, 0.0), (0, 0.48), (0.5, 0.155), (1, 0.48), (1, 0)].enumerated() { let to = NSPoint(x: r.minX + r.width * q.0, y: r.minY + r.height * q.1); n == 0 ? v.move(to: to) : v.line(to: to) }   // macOS joins its two lower layers: here only the lowest, under a line that runs between them
                    v.close(); NSGraphicsContext.current?.compositingOperation = .destinationIn; quiet.setFill(); v.fill(); NSGraphicsContext.current?.compositingOperation = .sourceOver }
                if self == .tiles { quiet.setFill(); NSRect(x: r.minX, y: r.minY, width: r.width * 0.55, height: r.height * 0.47).fill(using: .destinationIn) }   // macOS has no layers in this one: its smallest window
                return true }; t.isTemplate = true; return t
        }
        guard let i = Bundle.main.image(forResource: "menu-hopper")?.copy() as? NSImage else { return NSImage(systemSymbolName: "macwindow.on.rectangle", accessibilityDescription: nil)! }
        i.isTemplate = true; i.size = NSSize(width: size * 0.86, height: size * 0.86); return i       // it fills its picture to the edge, the symbols do not
    }
}

/// What stands where, counted from the top left. The view draws by it, and the mouse and the check ask it.
struct MenuPlan {
    static let width: CGFloat = 288, gap = Kit.near, corner = Kit.corner, inset = Kit.inset, card: CGFloat = 148, row: CGFloat = 48, low = Kit.low
    private(set) var places: [(entry: Entry, frame: CGRect)] = [], height: CGFloat = 0
    init(allowed: Bool) {
        var y: CGFloat = 0; let w = MenuPlan.width, g = MenuPlan.gap, low = MenuPlan.low
        if allowed {
            let c = (w - g) / 2; places = [(.all, CGRect(x: 0, y: 0, width: c, height: MenuPlan.card)), (.own, CGRect(x: c + g, y: 0, width: c, height: MenuPlan.card))]; y = MenuPlan.card + g
            places.append((.icon, CGRect(x: 0, y: y, width: w, height: MenuPlan.row))); y += MenuPlan.row + g
            places.append((.button, CGRect(x: 0, y: y, width: w - 2 * (low + g), height: low)))
            places.append((.tune, CGRect(x: w - 2 * low - g, y: y, width: low, height: low)))
        } else { places.append((.allow, CGRect(x: 0, y: 0, width: w - low - g, height: low))) }
        places.append((.quit, CGRect(x: w - low, y: y, width: low, height: low))); height = y + low
    }
    func hit(_ p: CGPoint) -> Entry? { places.first { $0.frame.contains(p) }?.entry }
    /// The signs to choose from, side by side in their piece.
    var chips: [(mark: Mark, frame: CGRect)] {
        guard let f = places.first(where: { $0.entry == .icon })?.frame.insetBy(dx: MenuPlan.inset, dy: MenuPlan.inset) else { return [] }
        let all = Mark.allCases, g = Kit.hair, w = (f.width - g * CGFloat(all.count - 1)) / CGFloat(all.count)
        return all.enumerated().map { i, m in (m, CGRect(x: f.minX + CGFloat(i) * (w + g), y: f.minY, width: w, height: f.height)) }
    }
    /// The sign at a place in that piece; the narrow room between two belongs to the nearer one.
    func chip(_ p: CGPoint) -> Mark? { hit(p) == .icon ? chips.min { abs($0.frame.midX - p.x) < abs($1.frame.midX - p.x) }?.mark : nil }
    /// The entry an arrow key leads to: sideways within a row, up and down to the nearest piece of the next one; the first row and the last meet.
    func next(_ e: Entry?, _ key: UInt16) -> Entry? {
        guard let from = places.first(where: { $0.entry == e })?.frame else { return key == 126 || key == 123 ? places.last?.entry : places.first?.entry }
        if key == 123 || key == 124 {
            let row = places.filter { $0.frame.minY == from.minY }, i = row.firstIndex { $0.entry == e }! + (key == 124 ? 1 : -1); return row.indices.contains(i) ? row[i].entry : e
        }
        let rows = Set(places.map(\.frame.minY)).sorted(), y = rows[(rows.firstIndex(of: from.minY)! + (key == 125 ? 1 : rows.count - 1)) % rows.count]
        return places.filter { $0.frame.minY == y }.min { abs($0.frame.midX - from.midX) < abs($1.frame.midX - from.midX) }?.entry
    }
}

@Observable final class MenuState { var plan = MenuPlan(allowed: true); var over: Entry?; var chip: Mark?; var all = Combo(mods: .maskCommand); var own = Combo(mods: .maskAlternate); var icons: [CGImage] = []; var front: CGImage? }   // chip: the sign under the pointer; icons: of the apps used last; front: of the app in front

/// A small window of plain glass: colour only in the icon.
private struct Mini: View {
    let icon: CGImage?, w: CGFloat, h: CGFloat, size: CGFloat; var strong = 1.0
    static let corner = Kit.inner(MenuPlan.corner, Kit.near)
    var body: some View {
        Raised(corner: Mini.corner, strong: strong)
            .overlay { if let icon { Image(decorative: icon, scale: 1).resizable().interpolation(.high).frame(width: size, height: size) } }
            .frame(width: w, height: h) }
}

/// The grid in small with the hint under it: full while the hint is shown, a dashed outline while it is not. No colour: the switch beside it has it.
private struct Small: View {
    let on: Bool
    private func pane(_ w: CGFloat) -> some View { RoundedRectangle(cornerRadius: 2, style: .continuous).fill(.white.opacity(0.5)).frame(width: w, height: 9) }   // drawing
    @ViewBuilder private var mark: some View { if on { Capsule().fill(.white.opacity(Kit.main)).frame(width: 16, height: 5) } else { Capsule().strokeBorder(.white.opacity(Kit.second), style: StrokeStyle(lineWidth: 0.75, dash: [2, 1.4])).frame(width: 16, height: 5) } }   // drawing
    var body: some View {
        Raised(corner: Kit.inner(MenuPlan.corner, MenuFace.free))
            .overlay { VStack(spacing: 3) { HStack(spacing: 2.5) { pane(13); pane(8.5) }; mark } }
            .frame(width: 33, height: 25) }
}

struct MenuFace: View {
    let state: MenuState, act: (Entry) -> Void
    static let type = NSFont.menuFont(ofSize: 0).pointSize   // the size macOS itself writes its menus in
    static let room: CGFloat = 60                            // free around the glass, for its shadow
    static let free: CGFloat = 9.5                           // around the small grid: what its height leaves above and below it
    private func keys(_ c: Combo) -> some View { HStack(spacing: 2) { Text(c.marks.joined()); if c.key == 48 { Image(systemName: "arrow.right.to.line").font(.system(size: 10, weight: Kit.sign)) } else { Text(c.letter) } } }
    private func icon(_ i: Int) -> CGImage? { state.icons.indices.contains(i) ? state.icons[i] : nil }
    /// One of the windows of the same app that look out from behind; the glass is clear, so only what looks out is drawn.
    private func behind(_ w: CGFloat, _ h: CGFloat, _ up: CGFloat, _ strong: Double, under: CGSize, _ under2: CGFloat) -> some View {
        Mini(icon: nil, w: w, h: h, size: 0, strong: strong).padding(.bottom, up).frame(width: 110, height: 77, alignment: .bottom)
            .overlay(alignment: .bottom) { RoundedRectangle(cornerRadius: Mini.corner, style: .continuous).frame(width: under.width, height: under.height).padding(.bottom, under2).blendMode(.destinationOut) }.compositingGroup()
    }
    /// Many windows of different apps, or a few of one.
    private func card(_ e: Entry) -> some View {
        VStack(spacing: 0) {
            Group { if e == .all { VStack(spacing: 5) { HStack(spacing: 5) { Mini(icon: icon(0), w: 62, h: 36, size: 26); Mini(icon: icon(1), w: 46, h: 36, size: 26) }; HStack(spacing: 5) { Mini(icon: icon(2), w: 46, h: 36, size: 26); Mini(icon: icon(3), w: 62, h: 36, size: 26) } } }
                else { ZStack(alignment: .bottom) { behind(70, 46, 30, 0.55, under: CGSize(width: 86, height: 52), 16); behind(86, 52, 16, 0.75, under: CGSize(width: 102, height: 59), 0); Mini(icon: state.front, w: 102, h: 59, size: 34) } } }.frame(height: 77, alignment: .bottom).padding(.top, 15)
            Text(e.name).font(Kit.font(MenuFace.type, Kit.strong)).padding(.top, 11)
            keys(e == .all ? state.all : state.own).font(Kit.font(MenuFace.type - 1, Kit.plain)).opacity(Kit.second).padding(.top, 1)
            Spacer(minLength: 0)
        }
    }
    private var signs: some View {
        HStack(spacing: Kit.hair) { ForEach(state.plan.chips, id: \.mark) { c in let on = Prefs.shared.mark == c.mark, shape = RoundedRectangle(cornerRadius: MenuPlan.corner - MenuPlan.inset, style: .continuous)
            Image(nsImage: c.mark.image(21)).renderingMode(.template).interpolation(.high).opacity(on || state.chip == c.mark ? 1 : Kit.second).frame(width: c.frame.width, height: c.frame.height)
                .background { if on { Raised(corner: MenuPlan.corner - MenuPlan.inset) } else { shape.fill(.white.opacity(state.chip == c.mark ? Kit.hover : 0)) } } } }
    }
    private var hint: some View {
        HStack(spacing: Kit.near) {
            Small(on: Prefs.shared.button)
            Text(Entry.button.name).font(Kit.font(MenuFace.type, Kit.strong)).lineLimit(1).fixedSize().frame(maxWidth: .infinity, alignment: .leading)   // no shortcut in it: the hint is in both grids, and both shortcuts can be changed
            Toggle("", isOn: .constant(Prefs.shared.button)).labelsHidden().toggleStyle(.switch).controlSize(.small).allowsHitTesting(false).animation(Kit.quick(), value: Prefs.shared.button)
        }.padding(.horizontal, MenuFace.free)     // as far from the left as from above and below
    }
    @ViewBuilder private func piece(_ e: Entry) -> some View {
        switch e {
        case .all, .own: card(e)
        case .icon: signs
        case .button: hint
        case .allow: HStack(spacing: Kit.near) { Image(systemName: "hand.raised").font(.system(size: Kit.lone, weight: Kit.sign)); Text(e.name).font(Kit.font(MenuFace.type, Kit.strong)) }
        case .tune, .quit: Image(systemName: e == .tune ? "gearshape" : "power").font(.system(size: Kit.lone, weight: Kit.sign))
        }
    }
    var body: some View {
        let p = state.plan
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(p.places, id: \.entry) { e, f in let round = e == .tune || e == .quit, shape = RoundedRectangle(cornerRadius: round ? f.height / 2 : MenuPlan.corner, style: round ? .circular : .continuous)
                piece(e).frame(width: f.width, height: f.height)
                    .background { shape.fill(.white.opacity(state.over == e && !(e == .icon && state.chip != nil) ? Kit.hover : 0)).animation(Kit.quick(), value: state.over) }
                    .modifier(Glass(on: false, corner: round ? f.height / 2 : MenuPlan.corner, style: round ? .circular : .continuous, calm: true))
                    .offset(x: f.minX, y: f.minY)
                    .accessibilityElement(children: .ignore).accessibilityLabel(e.name).accessibilityValue(e == .button ? (Prefs.shared.button ? "On" : "Off") : e == .icon ? Prefs.shared.mark.name : "").accessibilityHint(e == .button ? "Show the Settings button under the windows" : "").accessibilityAddTraits(.isButton).accessibilityAction { act(e) }
            }
        }
        .foregroundStyle(.white).frame(width: MenuPlan.width, height: p.height).padding(MenuFace.room)
        .environment(\.controlActiveState, .key).environment(\.layoutDirection, .leftToRight)
    }
}

final class MenuWindow: NSPanel {
    var key: (NSEvent) -> Void = { _ in }, left: () -> Void = {}
    var quiet = false                                        // in the check: macOS itself may give the keyboard to a window that could take it
    override var canBecomeKey: Bool { !quiet }; override var canBecomeMain: Bool { false }
    @objc var hasKeyAppearance: Bool { true }; @objc var _hasActiveAppearance: Bool { true }     // as in `GridPanel`: clear glass, not matte
    override func keyDown(with e: NSEvent) { key(e) }
    override func performKeyEquivalent(with e: NSEvent) -> Bool { key(e); return true }
    override func resignKey() { super.resignKey(); left() }
}

/// The mouse does not go through SwiftUI, as in the grid: the check can play it.
final class MenuHost: NSHostingView<MenuFace> {
    var moved: (CGPoint) -> Void = { _ in }, down: (CGPoint) -> Void = { _ in }, up: (CGPoint) -> Void = { _ in }
    private func at(_ e: NSEvent) -> CGPoint { let p = convert(e.locationInWindow, from: nil); return CGPoint(x: p.x - MenuFace.room, y: (isFlipped ? p.y : bounds.height - p.y) - MenuFace.room) }
    override func hitTest(_ p: NSPoint) -> NSView? { self }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func updateTrackingAreas() { super.updateTrackingAreas(); trackingAreas.filter { $0.owner === self }.forEach(removeTrackingArea); addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self)) }
    override func mouseMoved(with e: NSEvent) { moved(at(e)) }
    override func mouseDragged(with e: NSEvent) { moved(at(e)) }
    override func mouseExited(with e: NSEvent) { moved(CGPoint(x: -1, y: -1)) }
    override func mouseDown(with e: NSEvent) { down(at(e)) }
    override func mouseUp(with e: NSEvent) { up(at(e)) }
}

/// Over the sign itself: opens at the press, as a menu does, and lets the mouse go on to an entry without being released.
final class MenuSign: NSView {
    var press: () -> Void = {}, drag: (NSPoint, Bool) -> Void = { _, _ in }              // a place on the screen, and whether the button was let go there
    override func mouseDown(with e: NSEvent) { press() }
    override func rightMouseDown(with e: NSEvent) { press() }
    override func mouseDragged(with e: NSEvent) { drag(NSEvent.mouseLocation, false) }
    override func mouseUp(with e: NSEvent) { drag(NSEvent.mouseLocation, true) }
    override func rightMouseDragged(with e: NSEvent) { drag(NSEvent.mouseLocation, false) }
    override func rightMouseUp(with e: NSEvent) { drag(NSEvent.mouseLocation, true) }
}

final class BarMenu {
    static let shared = BarMenu()
    let state = MenuState(); private(set) var window: MenuWindow?; var origin: NSPoint?              // origin: only for the check, far outside the screen; then it never takes the keyboard
    var perform: (Entry) -> Void = { _ in }, shown: (Bool) -> Void = { _ in }, icons: () -> ([CGImage], CGImage?) = BarMenu.used
    private var monitor: Any?, anchor = NSRect.zero, allowed = true, pressed = false
    var open: Bool { window != nil }
    private(set) var secret = false                          // a password field had the keyboard before the menu took it

    /// Under the sign, its left edge at the left edge of the sign, but never beyond the screen.
    static func spot(_ a: NSRect, _ screen: NSRect, _ height: CGFloat) -> NSPoint { NSPoint(x: min(max(a.minX, screen.minX + 8), screen.maxX - MenuPlan.width - 8).rounded(), y: (a.minY - 6 - height).rounded()) }

    func toggle(under a: NSRect, screen: NSRect, allowed: Bool) { if open { close() } else { show(under: a, screen: screen, allowed: allowed) } }
    private func show(under a: NSRect, screen: NSRect, allowed: Bool) {
        self.allowed = allowed; anchor = a; pressed = false; state.over = nil; state.chip = nil; if allowed { (state.icons, state.front) = icons() }; state.plan = MenuPlan(allowed: allowed); state.all = Keys.shared.all; state.own = Keys.shared.own
        let r = MenuFace.room, size = NSSize(width: MenuPlan.width + 2 * r, height: state.plan.height + 2 * r), at = origin ?? BarMenu.spot(a, screen, state.plan.height)
        let w = MenuWindow(contentRect: NSRect(origin: NSPoint(x: at.x - r, y: at.y - r), size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        w.quiet = origin != nil; w.isReleasedWhenClosed = false; w.appearance = NSAppearance(named: .darkAqua); w.backgroundColor = .clear; w.isOpaque = false; w.hasShadow = false; w.level = .popUpMenu; w.animationBehavior = .none; w.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient, .ignoresCycle]; w.hidesOnDeactivate = false
        w.setAccessibilityLabel("Glasshopper")
        let h = MenuHost(rootView: MenuFace(state: state, act: { [weak self] in self?.act($0) })); h.sizingOptions = []; h.safeAreaRegions = []; h.frame = NSRect(origin: .zero, size: size); w.contentView = h
        h.moved = { [weak self] in self?.point($0) }
        h.down = { [weak self] p in guard let self else { return }; pressed = true; point(p); if !CGRect(x: 0, y: 0, width: MenuPlan.width, height: state.plan.height).contains(p) { close() } }
        h.up = { [weak self] p in guard let self, pressed else { return }; pressed = false; if let e = state.plan.hit(p) { act(e, at: p) } }
        w.key = { [weak self] in self?.key($0) }; w.left = { [weak self] in self?.close() }
        window = w; secret = origin == nil && IsSecureEventInputEnabled(); if origin == nil { w.makeKeyAndOrderFront(nil) } else { w.orderFrontRegardless() }
        w.displayIfNeeded()
        // a click anywhere else; one on the sign itself belongs to the sign, which closes the menu
        if origin == nil { monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in guard let self, !anchor.contains(NSEvent.mouseLocation) else { return }; close() } }   // in the check the user goes on working and clicking
        shown(true)
    }
    func close() {
        guard let w = window else { return }; window = nil; secret = false; w.left = {}
        if let monitor { NSEvent.removeMonitor(monitor) }; monitor = nil
        w.orderOut(nil); w.contentView = nil; shown(false)
    }
    /// The button was pressed on the sign and is still held, or let go over an entry.
    func drag(_ p: NSPoint, _ done: Bool) {
        guard let w = window else { return }; let q = CGPoint(x: p.x - w.frame.minX - MenuFace.room, y: w.frame.maxY - p.y - MenuFace.room)
        point(q); if done, let e = state.plan.hit(q) { act(e, at: q) }
    }
    private func point(_ p: CGPoint) { let e = state.plan.hit(p), c = state.plan.chip(p); if e != state.over { state.over = e }; if c != state.chip { state.chip = c } }
    /// The apps of the last windows, each once, and the app in front, whose windows the second shortcut goes through.
    static func used() -> ([CGImage], CGImage?) {
        var seen: [pid_t] = []; for w in Windows.shared.list() where !seen.contains(w.pid) { seen.append(w.pid); if seen.count == 4 { break } }
        return (seen.compactMap(Windows.shared.icon), (NSWorkspace.shared.frontmostApplication?.processIdentifier ?? seen.first).flatMap(Windows.shared.icon))
    }
    private func key(_ e: NSEvent) {
        let m = e.modifierFlags.intersection([.command, .option, .control, .shift])
        if m == .command, Int64(e.keyCode) == Letters.now.quit { act(.quit); return }
        if m.contains(.command), Combo.label(Int64(e.keyCode), in: TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(), command: true) == "," { if allowed { if m == .command { act(.tune) } }; return }
        guard m.isEmpty else { return }
        switch e.keyCode {
        case 53: close()
        case 36, 76, 49: if !e.isARepeat, let o = state.over { act(o) }
        case 123 where state.over == .icon: turn(-1)
        case 124 where state.over == .icon: turn(1)
        case 123, 124, 125, 126: state.chip = nil; state.over = state.plan.next(state.over, e.keyCode)
        default: break
        }
    }
    private func turn(_ n: Int) { let all = Mark.allCases, i = all.firstIndex(of: Prefs.shared.mark)!; Prefs.shared.mark = all[(i + n + all.count) % all.count] }
    private func act(_ e: Entry, at p: CGPoint? = nil) {
        if e == .icon { if let p { if let c = state.plan.chip(p) { Prefs.shared.mark = c } } else { turn(1) }; return }   // without a mouse, the next one
        if e == .button { Prefs.shared.button.toggle(); return }             // the menu stays: the switch shows what happened
        let s = secret; close(); secret = s; perform(e); secret = false
    }
}
