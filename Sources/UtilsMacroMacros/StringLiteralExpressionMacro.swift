import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

import Foundation

/// A freestanding expression macro that takes one string literal, validates it at compile time,
/// and expands to an expression of a different type.
///
/// Conforming types provide only two things: how to reject bad input (`validateInput(string:)`)
/// and the expression the literal should become (`returnValue(input:)`). Pulling the argument out
/// of the macro call, checking that it really is a plain string literal, and reporting bad input
/// as a diagnostic are handled here, so every macro of this shape behaves the same way.
///
/// Used by ``StaticURLMacro``, ``StaticSystemUIImageMacro``, ``StaticSystemImageMacro``,
/// and ``StaticHexColorMacro``.
protocol StringLiteralExpressionMacro: ExpressionMacro {
    /// Checks that the literal's contents are valid for the target type.
    ///
    /// - Parameter string: The text between the quotes of the string literal.
    /// - Throws: ``UtilsMacroError`` (or any other error) when the input is invalid. The error's
    ///   description is shown to the caller as a compile-time diagnostic.
    static func validateInput(string: String) throws

    /// Builds the expression that replaces the macro call.
    ///
    /// - Parameter input: The original string literal expression, suitable for interpolation into
    ///   the returned expression.
    /// - Returns: The expression to expand to.
    static func returnValue(input: String) -> ExprSyntax
}

extension String {
    var quated: ExprSyntax {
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
