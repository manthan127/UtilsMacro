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
    
    func getReplacementNode(node: VariableDeclSyntax) -> String {
        let bindingSpecifier = node.bindingSpecifier
        let attributes = node.attributes //TODO: modify this to only first inner macro to have params
        
        return AutoDecodableMacro.extractVariableSyntax(node).map {
            "\(attributes)\(bindingSpecifier)\($0.name)\($0.typeAnnotation)" + ($0.initializer.map{"\($0)"} ?? "")
        }.joined(separator: "\n")
    }
    
    func findInnerMacro(_ varDecl: VariableDeclSyntax) -> AttributeSyntax? {
        for attr in varDecl.attributes {
            if let attribute = attr.as(AttributeSyntax.self),
               attribute.attributeName.trimmedDescription == "decodedFromString" {
                return attribute
            }
        }
        return nil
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
