// The design system of the app in one place: every light, line, weight, distance and time the grid, the settings and the menu are drawn with.
// Nothing else may write such a number itself. What the user changes in the settings is in `Choice.Look`; its starting values are taken from here.
import AppKit
import SwiftUI

enum Kit {
    // MARK: distances. A step of the scale is the only free room between two things
    static let hair: CGFloat = 4, inset: CGFloat = 6, near: CGFloat = 8, air: CGFloat = 12, side: CGFloat = 20, apart: CGFloat = 24
    // inset: around a picture and anything nested; near: icon to word, between the pieces of the menu; air: around the text of a card, between cards; side: the ends of a button; apart: between the windows and the settings
    static let low: CGFloat = 44, lone: CGFloat = 16                                      // height of every button; size of a sign that stands alone

    // MARK: corners. Outside `corner`, inside the outer one minus the inset, buttons that are one word or one sign are capsules and circles
    static let corner: CGFloat = 16, least: CGFloat = 3
    static func inner(_ outer: CGFloat, _ inset: CGFloat) -> CGFloat { max(min(least, outer), outer - inset) }

    // MARK: text. Two weights and two strengths
    static let strong = 550, plain = 450
    static let second = 0.6, off = 0.4                                                   // a value, a shortcut, a title; something that cannot be pressed now
    static let sign = Font.Weight.medium, signs = NSFont.Weight.medium                   // every symbol; the same for pictures made by AppKit
    static func font(_ size: CGFloat, _ weight: Int) -> Font { Font(Name.weight(weight, size) as CTFont) }

    // MARK: lights
    static let hover = 0.05                                                              // anything under the pointer or chosen by the arrows gets this much lighter, never more
    static let rim = 0.06, rimLine: CGFloat = 0.75                                       // the edge of a piece of glass
    static let edge = 0.12, edgeLine: CGFloat = 0.5                                      // the edge of what lies in the glass: a picture, a track
    static let empty = 0.07, well = 0.26                                                 // white where a picture is missing; black of a track
    static let panel = 0.5, note = 0.72, blur = 14.0                                     // black in the glass of the menu and of an answer, and the blur under both: small letters lie on them
    static let main = 0.85                                                               // the accent colour of the one main button

    // MARK: times
    static func quick() -> Animation { .easeOut(duration: Tuning.calm ? 0 : 0.12) }      // an answer to the pointer
    static let softly = 0.2; static func soft() -> Animation { .easeOut(duration: Tuning.calm ? 0 : softly) }   // something comes or goes
}

/// Plain glass that stands out of the glass under it: a small window, the chosen one of several signs. `strong`: less for what lies behind.
struct Raised: View {
    let corner: CGFloat; var strong = 1.0
    static func light(_ top: Double, _ bottom: Double) -> LinearGradient { LinearGradient(colors: [.white.opacity(top), .white.opacity(bottom)], startPoint: .top, endPoint: .bottom) }
    var body: some View { let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        shape.fill(Raised.light(0.24 * strong, 0.10 * strong)).overlay { shape.strokeBorder(Raised.light(0.5 * strong, 0.1), lineWidth: 1) } }
}
/// The light glass of everything that is set: the fill of a slider, the field of a shortcut.
struct Filled: View {
    let shape: RoundedRectangle, lively: Bool
    var body: some View {
        shape.fill(LinearGradient(colors: [.white.opacity(0.12), .white.opacity(0.42)], startPoint: .leading, endPoint: .trailing))
            .overlay { shape.fill(Raised.light(0.16, 0)) }
            .overlay { shape.fill(.white.opacity(lively ? 2 * Kit.hover : 0)) }          // twice: half of it is lost on so light a ground
            .overlay { shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.12), .white.opacity(0.7)], startPoint: .leading, endPoint: .trailing), lineWidth: Kit.rimLine) }
    }
}
