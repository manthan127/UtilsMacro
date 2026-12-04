#if canImport(UIKit)
import SwiftSyntax
import UIKit
import SwiftUI

/// The implementation behind the `#staticSystemUIImage` macro.
public struct StaticSystemUIImageMacro: StringLiteralExpressionMacro {
    static func validateInput(string: String) throws {
        if UIImage(systemName: string) == nil {
            throw UtilsMacroError.invalidImageName
        }
    }
    
    static func returnValue(input: ExprSyntax) -> ExprSyntax {
        "UIKit.UIImage(systemName: \(input.quoted))"
    }
}

/// The implementation behind the `#staticSystemImage` macro.
public struct StaticSystemImageMacro: StringLiteralExpressionMacro {
    static func validateInput(string: String) throws {
        if UIImage(systemName: string) == nil {
            throw UtilsMacroError.invalidImageName
        }
    }
    
    static func returnValue(input: ExprSyntax) -> ExprSyntax {
        "SwiftUI.Image(systemName: \(input.quoted))"
    }
}
#endif
