import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

struct VariableDetails {
    let name: String
    let dataType: String
    
    let rawVal: String?
    let defaultValue: String?
    let fromString: Bool
    
    var makeCase: String {
        if let rawVal {
            "case " + name + " = \"\(rawVal)\""
        } else {
            "case " + name
        }
    }
    
    var makeDecodingLine: String {
        if fromString {
            var def = "", tryStr = "try"
            if let defaultValue {
                tryStr = "(" + tryStr + "?"
                def = ") ?? \(defaultValue)"
            }
            return "self.\(name) = \(tryStr) Self.decodeFuncKeyed(container: container, forKey: .\(name))" + def
        }
        
        return "self.\(name) = try container.decode(\(dataType).self, forKey: .\(name))"
    }
}

extension Array where Element == VariableDetails {
    func joinedMap(_ keyPath: KeyPath<VariableDetails, String>) -> String {
        map{ $0[keyPath: keyPath] }
            .joined(separator: "\n")
    }
}

struct TableMacro: MemberMacro {
    static func decodeFunc() -> DeclSyntax {
            """
            static func decodeFuncKeyed<Value: Decodable & LosslessStringConvertible, C: CodingKey>(
                container: KeyedDecodingContainer<C>,
                forKey key: C
            ) throws -> Value {
                do {
                    return try container.decode(Value.self, forKey: key)
                } catch {
                    let stringValue = try container.decode(String.self, forKey: key)
                    if let value = Value(stringValue) {
                        return value
                    }
                    throw DecodingError.dataCorruptedError(
                        forKey: key,
                        in: container,
                        debugDescription: "Failed to initialize \\(Value.self) from string '\\(stringValue)'"
                    )
                }
            }
            """
    }
    
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let varDetails = try declaration.memberBlock.members
            .compactMap {
                try getParamDetails($0.decl)
            }
            .flatMap { $0 }
        
        return [
            """
            enum CodingKeys: String, CodingKey {
            \(raw: varDetails.joinedMap(\.makeCase))
            }
            """,
            decodeFunc(),
            """
            init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                \(raw: varDetails.joinedMap(\.makeDecodingLine))
            }
            """
        ]
    }
}

extension TableMacro {
    // Look for @DecodedFromString(...) on this property
    static func getParamDetails(_ decl: DeclSyntax?) throws -> [VariableDetails]? {
        guard let varDecl = decl?.as(VariableDeclSyntax.self) else {return nil}
        
        let varDetails = getVariableNamesAndType(varDecl)
        
        if let attribute = findInnerMacro(varDecl) {
            let (name, defaultValue) = getMacroInputs(attribute: attribute)
            let varDetail = varDetails.first!
            return [
                VariableDetails(name: varDetail.variableName, dataType: varDetail.dataType, rawVal: name, defaultValue: defaultValue, fromString: true)
            ]
        }
        
        return varDetails.map {
            VariableDetails(name: $0.variableName, dataType: $0.dataType, rawVal: nil, defaultValue: nil, fromString: false)
        }
    }
    
    static func findInnerMacro(_ varDecl: VariableDeclSyntax) -> AttributeSyntax? {
        for attr in varDecl.attributes {
            if let attribute = attr.as(AttributeSyntax.self),
               attribute.attributeName.trimmedDescription == "decodedFromString" {
                return attribute
            }
        }
        return nil
    }
    
    static func getMacroInputs(attribute: AttributeSyntax) -> (String?, String?) {
        var name, defaultValue: String?
        
        attribute.arguments?.as(LabeledExprListSyntax.self)?.forEach {
            let labelName = $0.label!.trimmedDescription
            
            switch labelName {
            case "name":
                name = $0.expression.as(StringLiteralExprSyntax.self)?.representedLiteralValue
            case "defaultValue":
                defaultValue = $0.expression.trimmedDescription
            default: break
            }
        }
        
        return (name, defaultValue)
    }
    
    static func getVariableNamesAndType(_ varDecl: VariableDeclSyntax) -> [(variableName: String, dataType: String)] {
        let bindings = varDecl.bindings
        var variables: [(String, String)] = []
        var variableNames: [String] = []
        
        for binding in bindings {
            variableNames.append(binding.pattern.trimmedDescription)
            
            if let type = binding.typeAnnotation?.type {
                variables += variableNames.map {
                    ($0, type.trimmedDescription)
                }
                variableNames = []
            }
        }
        
        return variables
    }
}
