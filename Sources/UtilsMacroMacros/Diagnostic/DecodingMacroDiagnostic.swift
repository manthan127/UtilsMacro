import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

enum DecodingMacroDiagnostic: DiagnosticMessage {
    case multipleVariables(VariableDeclSyntax)
    case notUsingMacro
    case immutablePropertyWithInitialValue(TokenSyntax)
    
    var rawValue: String {
        switch self {
        case .multipleVariables:
            "multipleVariables"
        case .notUsingMacro:
            "notUsingMacro"
        case .immutablePropertyWithInitialValue:
            "immutablePropertyWithInitialValue"
        }
    }
    
    var message: String {
        switch self {
        case .multipleVariables:
            "@decodedFromString can not have parameter when used on multiple variable"
        case .notUsingMacro:
            "@decodedFromString is not used inside"
        case .immutablePropertyWithInitialValue(_): 
            "Immutable property will not be decoded because it is declared with an initial value which cannot be overwritten"
        }
    }
    
    var diagnosticID: MessageID {
        MessageID(domain: diagnosticDomain, id: rawValue)
    }
    
    var severity: DiagnosticSeverity {
        switch self {
        case .multipleVariables: .error
        case .notUsingMacro, .immutablePropertyWithInitialValue(_): .warning
        }
    }
    
    var fixes: [FixIt] {
        switch self {
        case .multipleVariables(let node): [
            FixIt(
                message: FixItMessageStruct(
                    message: "Declare properties separately",
                    fixItID: MessageID(domain: diagnosticDomain, id: rawValue + "_fixit_1")
                ),
                changes: [
                    FixIt.Change.replace(oldNode: node, newNode: getReplacementNode(node: node))
                ]
            )
        ]
        case .notUsingMacro: []
        case .immutablePropertyWithInitialValue(let node): [
            FixIt(
                message: FixItMessageStruct(
                    message: "Make the property mutable instead",
                    fixItID: MessageID(domain: diagnosticDomain, id: rawValue + "_fixit_1")
                ),
                changes: [
                    FixIt.Change.replace(oldNode: node, newNode: "var")
                ]
            )
        ]
        }
    }
    
    func makeMacroWithRemovedParams(_ attributes: AttributeListSyntax) -> AttributeListSyntax {
        guard let innerMacro = AutoDecodableMacro.findInnerMacro(attributes) else {
            return attributes
        }
        let attribute = AttributeSyntax.init(stringLiteral: "@" + innerMacroStr + " ")
        
        var attributes = attributes
        if let index = attributes.firstIndex(where: { $0 == .attribute(innerMacro) }) {
            attributes[index] = .attribute(attribute)
        }

        return attributes
    }
    
    func getReplacementNode(node: VariableDeclSyntax) -> String {
        let varSyntax = AutoDecodableMacro.extractVariableSyntax(node)
        
        guard let x = varSyntax.first else { return "" }
        let attributes = makeMacroWithRemovedParams(node.attributes)
        
        let a = x.make(attributes: node.attributes, bindingSpecifier: node.bindingSpecifier)
        let b = varSyntax.dropFirst().map {
            $0.make(attributes: attributes, bindingSpecifier: node.bindingSpecifier)
        }
        
        return ([a] + b).joined(separator: "\n")
    }
}

struct FixItMessageStruct: FixItMessage {
    let message: String
    let fixItID: SwiftDiagnostics.MessageID
}


extension MacroExpansionContext {
    func diagnose(_ message: DecodingMacroDiagnostic, node: SyntaxProtocol) {
        self.diagnose(Diagnostic(node: node, message: message, fixIts: message.fixes))
    }
}

extension FixIt.Change {
    static func replace(oldNode: some SyntaxProtocol, newNode: String) -> FixIt.Change {
        FixIt.Change.replace(oldNode: Syntax(oldNode), newNode: Syntax(TokenSyntax(stringLiteral: newNode)))
    }
}
