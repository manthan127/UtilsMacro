#if canImport(SwiftUI)
import SwiftSyntax
import SwiftUI

/// The implementation behind the `#staticHexColor` macro.
public struct StaticHexColorMacro: StringLiteralExpressionMacro {
    static func getColorComponents(hex: String) -> (Double, Double, Double, Double)? {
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
        
        return (Double(r), Double(g), Double(b), Double(a))
    }
    
    static func validateInput(string: String) throws {
        if getColorComponents(hex: string) == nil {
            throw UtilsMacroError.invalidHexColor
        }
    }
    
    static func returnValue(input: String) -> ExprSyntax {
        let (r, g, b, a) = getColorComponents(hex: input)!
        return "Color(.sRGB, red: \(raw: r)/255, green: \(raw: g)/255, blue: \(raw: b)/255, opacity: \(raw: a)/255)"
    }
}
#endif
