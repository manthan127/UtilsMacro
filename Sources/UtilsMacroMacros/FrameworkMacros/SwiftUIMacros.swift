#if canImport(SwiftUI)
import SwiftSyntax
import SwiftUI

struct Double4 {
    let r,g,b,a: Double
    init(_ r: UInt64, _ g: UInt64, _ b: UInt64, _ a: UInt64) {
        self.r = Double(r)
        self.g = Double(g)
        self.b = Double(b)
        self.a = Double(a)
    }
}

/// The implementation behind the `#staticHexColor` macro.
struct StaticHexColorMacro: StringLiteralExpressionMacro {
    static func removePreFix(hex: String) -> String {
        if hex.hasPrefix("#")  {
            return String(hex.dropFirst())
        }
        
        return hex
    }
    static func getColorComponents(hex: String) -> Double4? {
        let hex = removePreFix(hex: hex)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        
        switch hex.count {
        case 6:
            return Double4(int >> 16, int >> 8 & 0xFF, int & 0xFF, 255)
        case 8:
            return Double4(int >> 24 & 0xFF, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            return nil
        }
    }
    
    static func validateInput(string: String) throws {
        if getColorComponents(hex: string) == nil {
            throw UtilsMacroError.invalidHexColor
        }
    }
    
    static func returnValue(input: String) -> ExprSyntax {
        let c = getColorComponents(hex: input)!
        return "Color(.sRGB, red: \(raw: c.r)/255, green: \(raw: c.g)/255, blue: \(raw: c.b)/255, opacity: \(raw: c.a)/255)"
    }
}
#endif
