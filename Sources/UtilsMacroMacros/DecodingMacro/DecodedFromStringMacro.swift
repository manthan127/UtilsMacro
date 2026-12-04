import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// The implementation behind the `@decodedFromString` attribute.
///
/// The attribute adds no code of its own. It exists so that ``AutoDecodableMacro`` can recognize a
/// property that may arrive as a string and read that property's `name:` and `defaultValue:`
/// arguments. On its own it is a no-op.
public struct DecodedFromStringMacro: PeerMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        // Does nothing! Purely a metadata carrier for the outer macro.
        // assuming user will always use this on a variable, show warning if used ant where else
        return []
    }
}
