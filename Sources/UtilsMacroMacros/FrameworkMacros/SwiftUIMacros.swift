import SwiftSyntax
#if canImport(SwiftUI)
import SwiftUI

/// The implementation behind the `#staticHexColor` macro.
struct StaticHexColorMacro: StringLiteralExpressionMacro {
    static func getD(hex: String) -> (Double, Double, Double, Double)? {
        var hex = hex
        if hex.hasPrefix("#") {
            hex = String(hex.dropFirst())
        }
        
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        
        let r, g, b, a: UInt64
        switch hex.count {
        case 6:
            (r, g, b, a) = (int >> 16, int >> 8 & 0xFF, int & 0xFF, 255)
        case 8:
            (r, g, b, a) = (int >> 24 & 0xFF, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            return nil
        }
        
        return (Double(r) / 255, Double(g) / 255, Double(b) / 255, Double(a) / 255)
    }
    
    static func validateInput(string: String) throws {
        if getD(hex: string) == nil {
            throw UtilsMacroError.invalidHexColor
        }
    }
    
    static func returnValue(input: String) -> ExprSyntax {
        let (r, g, b, a) = getD(hex: input)!
        return "Color(.sRGB, red: \(raw: r), green: \(raw: g), blue: \(raw: b), opacity: \(raw: a))"
    }
}
#endif
