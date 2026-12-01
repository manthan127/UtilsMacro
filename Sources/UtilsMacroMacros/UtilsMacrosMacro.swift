import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

import Foundation

/// The implementation behind the `#staticURL` macro.
struct StaticURLMacro: StringLiteralExpressionMacro {
    static func validateInput(string: String) throws {
        if Foundation.URL(string: string) == nil {
            throw UtilsMacroError.invalidURL
        }
    }
    
    static func returnValue(input: String) -> ExprSyntax {
        "Foundation.URL(string: \(input.quated))!"
    }
}

@main
struct UtilsMacroPlugin: CompilerPlugin {
    static var iOSMacros: [Macro.Type] {
        #if canImport(UIKit)
        [
            StaticSystemUIImageMacro.self,
            StaticSystemImageMacro.self
        ]
        #else
        []
        #endif
    }
    
    static var swiftUIMacros: [Macro.Type] {
        #if canImport(SwiftUI)
        [
            StaticHexColorMacro.self
        ]
        #else
        []
        #endif
    }
    
    let providingMacros: [Macro.Type] = [
        StaticURLMacro.self,
        DecodedFromStringMacro.self,
        AutoDecodableMacro.self,
    ] + UtilsMacroPlugin.iOSMacros + UtilsMacroPlugin.swiftUIMacros
}
