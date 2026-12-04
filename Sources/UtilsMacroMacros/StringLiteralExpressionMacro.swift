import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

import Foundation

/// A freestanding expression macro that takes one string literal, validates it at compile time,
/// and expands to an expression of a different type.
protocol StringLiteralExpressionMacro: ExpressionMacro {
    static func validateInput(string: String) throws

    static func returnValue(input: String) -> ExprSyntax
}

extension String {
    var quoted: ExprSyntax {
        "\"\(raw: self)\""
    }
}

extension StringLiteralExpressionMacro {
    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) throws -> ExprSyntax {
        guard let argument = node.arguments.first?.expression,
              let literal = argument.as(StringLiteralExprSyntax.self),
              case .stringSegment(let segment) = literal.segments.first
        else {
            throw UtilsMacroError.notAStringLiteral
        }
        
        try validateInput(string: segment.content.text)
        
        return returnValue(input: segment.content.text)
    }
}
