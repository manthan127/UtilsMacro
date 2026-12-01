import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

import Foundation

public struct StaticURLMacro: StringToDataTypeMacro {
    static func validateInput(string: String) throws {
        if Foundation.URL(string: string) == nil {
            throw StaticURLMacroError.invalidURL
        }
    }
    
    static func returnValue(input: SwiftSyntax.ExprSyntax) -> SwiftSyntax.ExprSyntax {
        "Foundation.URL(string: \(input))!"
    }
}

#if os(iOS)
import UIKit
import SwiftUI

public struct StaticSystemUIImage: StringToDataTypeMacro {
    static func validateInput(string: String) throws {
        if UIImage(systemName: string) == nil {
            throw StaticURLMacroError.invalidImageName
        }
    }
    
    static func returnValue(input: SwiftSyntax.ExprSyntax) -> SwiftSyntax.ExprSyntax {
        "UIKit.UIImage(systemName: \(input))"
    }
}


public struct StaticSystemImage: StringToDataTypeMacro {
    static func validateInput(string: String) throws {
        if UIImage(systemName: string) == nil {
            throw StaticURLMacroError.invalidImageName
        }
    }
    
    static func returnValue(input: SwiftSyntax.ExprSyntax) -> SwiftSyntax.ExprSyntax {
        "SwiftUI.Image(systemName: \(input))"
    }
}
#endif

#if canImport(SwiftUI)
import SwiftUI
extension Color {
    init(hex: String) throws {
        var hex = hex
        if hex.hasPrefix("#") {
            hex = String(hex.dropFirst())
        }
        
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (r, g, b, a) = (int >> 16, int >> 8 & 0xFF, int & 0xFF, 255)
        case 8:
            (r, g, b, a) = (int >> 24 & 0xFF, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            throw StaticURLMacroError.invalidImageName
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

public struct StaticHexColor: StringToDataTypeMacro {
    static func validateInput(string: String) throws {
        let _ = try Color(hex: string)
    }
    
    static func returnValue(input: SwiftSyntax.ExprSyntax) -> SwiftSyntax.ExprSyntax {
        "try! Color(hex: \(input))"
    }
}
#endif

@main
struct UtilsMacroPlugin: CompilerPlugin {
#if os(iOS)
    static let extraMacros: [Macro.Type] = [
        StaticSystemUIImage.self,
        StaticSystemImage.self
    ]
#else
    static let extraMacros: [Macro.Type] = []
#endif

    let providingMacros: [Macro.Type] = [
        StaticURLMacro.self,
        DecodedFromString.self,
        TableMacro.self,
    ] + UtilsMacroPlugin.extraMacros
}
