import SwiftUI

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if s.hasPrefix("#") { s.removeFirst() }

        var a: UInt64 = 255, r: UInt64 = 0, g: UInt64 = 0, b: UInt64 = 0

        func comp(_ start: Int, _ len: Int) -> UInt64 {
            let startIdx = s.index(s.startIndex, offsetBy: start)
            let endIdx = s.index(startIdx, offsetBy: len)
            var v: UInt64 = 0
            Scanner(string: String(s[startIdx..<endIdx])).scanHexInt64(&v)
            return v
        }

        switch s.count {
        case 6:
            r = comp(0, 2); g = comp(2, 2); b = comp(4, 2)
        case 8:
            a = comp(0, 2); r = comp(2, 2); g = comp(4, 2); b = comp(6, 2)
        default:
            self = .gray; return
        }

        self = Color(.sRGB,
                     red: Double(r)/255,
                     green: Double(g)/255,
                     blue: Double(b)/255,
                     opacity: Double(a)/255)
    }

    var hexString: String {
        #if canImport(UIKit)
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if ui.getRed(&r, green: &g, blue: &b, alpha: &a) {
            return String(format: "#%02X%02X%02X",
                          Int(round(r*255)), Int(round(g*255)), Int(round(b*255)))
        }
        #elseif canImport(AppKit)
        let ns = NSColor(self).usingColorSpace(.sRGB) ?? NSColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ns.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X",
                      Int(round(r*255)), Int(round(g*255)), Int(round(b*255)))
        #endif
    }
}
