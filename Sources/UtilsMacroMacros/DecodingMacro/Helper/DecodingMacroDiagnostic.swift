import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

enum DecodingMacroDiagnostic: DiagnosticMessage {
    case multipleVariables
    case notUsingMacro
    
    var message: String {
        switch self {
        case .multipleVariables: "@decodedFromString can not have parameter when used on multiple variable"
        case .notUsingMacro : "@decodedFromString is not used inside"
        }
    }
    
    var diagnosticID: MessageID {
        MessageID(domain: "MyMacroMacros", id: "rawValue")
    }
    
    var severity: DiagnosticSeverity {
        switch self {
        case .multipleVariables: .error
        case .notUsingMacro: .warning
        }
    }
}

extension MacroExpansionContext {
    func diagnose(node: SyntaxProtocol, message: DecodingMacroDiagnostic) {
        self.diagnose(Diagnostic(node: node, message: message))
//        self.addDiagnostics(from: <#T##any Error#>, node: <#T##SyntaxProtocol#>)
    }
}
