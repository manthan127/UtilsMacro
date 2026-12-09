import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

enum DecodingMacroDiagnostic: DiagnosticMessage {
    case multipleVariables
    case notUsingMacro
    case immutablePropertyWithInitialValue(TokenSyntax)
    
    var rawValue: String {
        switch self {
        case .multipleVariables: "multipleVariables"
        case .notUsingMacro: "notUsingMacro"
        case .immutablePropertyWithInitialValue: "immutablePropertyWithInitialValue"
        }
    }
    
    var message: String {
        switch self {
        case .multipleVariables : "@decodedFromString can not have parameter when used on multiple variable"
        case .notUsingMacro     : "@decodedFromString is not used inside"
        case .immutablePropertyWithInitialValue(_): "Immutable property will not be decoded because it is declared with an initial value which cannot be overwritten"
        }
    }
    
    var diagnosticID: MessageID {
        MessageID(domain: "UtilsMacroMacros", id: rawValue)
    }
    
    var severity: DiagnosticSeverity {
        switch self {
        case .multipleVariables: .error
        case .notUsingMacro, .immutablePropertyWithInitialValue(_): .warning
        }
    }
    
    var fixes: [FixIt] {
        switch self {
        case .multipleVariables, .notUsingMacro: []
        case .immutablePropertyWithInitialValue(let node): [
            FixIt(
                message: FixItMessageStruct(
                    message: "Make the property mutable instead",
                    fixItID: MessageID(domain: "UtilsMacroMacros", id: rawValue + "_fixit_1")
                ),
                changes: [
                    FixIt.Change.replace(oldNode: Syntax(node), newNode: Syntax(TokenSyntax(stringLiteral: "var")))
                ]
            )
        ]
        }
    }
}

struct FixItMessageStruct: FixItMessage {
    let message: String
    let fixItID: SwiftDiagnostics.MessageID
}


extension MacroExpansionContext {
    func diagnose(node: SyntaxProtocol, message: DecodingMacroDiagnostic, highlights: [Syntax]? = nil) {
        self.diagnose(Diagnostic(node: node, message: message, highlights: highlights, fixIts: message.fixes))
    }
}
