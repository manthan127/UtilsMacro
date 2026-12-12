import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

struct Flags {
    var foundInnerMacro = false
    var paramsWithMultipleVariables = false
}

// assuming user will always use this on a variable, show warning if used any where else
public struct DecodedFromStringMacro: PeerMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        return []
    }
}

// TODO: only tested/working with struct right now, test with class,actor and enums
// TODO: calculated properties and variable with unwritten datatype is problem
// TODO: add option to enable or disable CodingKeys
// TODO: warning/error if two different properties has same expected name from json // make any one computed property
public struct AutoDecodableMacro: MemberMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        var flags = Flags()
        let properties = declaration.memberBlock.members
            .flatMap {
                getParamDetails(
                    $0.decl, context: context,
                    flags: &flags
                )
            }
        
        if !flags.foundInnerMacro {
            context.diagnose(.notUsingMacro, node: node)
            return []
        }
        
        if flags.paramsWithMultipleVariables || !properties.contains(where: {$0.macroAttached}) {
            return []
        }
        
        return [
            """
            enum CodingKeys: String, CodingKey {
            \(raw: properties.joinedMap(\.makeCase))
            }
            """,
            """
            init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                \(raw: properties.joinedMap(\.makeDecodingLine))
            }
            """, 
            "\(raw: decodeLenient())"
        ]
    }
}

extension AutoDecodableMacro {
    static func getParamDetails(
        _ decl: DeclSyntax?,
        context: some MacroExpansionContext,
        flags: inout Flags
    ) -> [VariableProperties] {
        guard let varDecl = decl?.as(VariableDeclSyntax.self) else { return [] }
        
        let varDetails = getVariableNamesAndType(varDecl, context: context)
        
        guard let attribute = findInnerMacro(varDecl) else {
            return varDetails.asVariableProperties(rawVal: nil, defaultValue: nil, macroAttached: false)
        }
        
        flags.foundInnerMacro = true
        let (name, defaultValue) = getMacroInputs(attribute: attribute)
        
        if varDetails.count == 1 {
            return [varDetails.asVariableProperties(rawVal: name, defaultValue: defaultValue, macroAttached: true).first!]
        }
        
        // many variable
        if (name == nil && defaultValue == nil) { // no value in params
            return varDetails.asVariableProperties(rawVal: nil, defaultValue: nil, macroAttached: true)
        }
        
        // once found this error no need to collect variable data just look for errors and warnings no data collecting for expansion
        context.diagnose(.multipleVariables(varDecl), node: attribute)
        flags.paramsWithMultipleVariables = true
        return []
    }
    
    /// Finds the `@decodedFromString` attribute attached to `varDecl`, if there is one.
    static func findInnerMacro(_ varDecl: VariableDeclSyntax) -> AttributeSyntax? {
        for attr in varDecl.attributes {
            if let attribute = attr.as(AttributeSyntax.self),
               attribute.attributeName.trimmedDescription == "decodedFromString" {
                return attribute
            }
        }
        return nil
    }
    
    static func getMacroInputs(attribute: AttributeSyntax) -> (name: String?, defaultValue: String?) {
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
    
    static func getVariableNamesAndType(
        _ varDecl: VariableDeclSyntax,
        context: some MacroExpansionContext
    ) -> [VariableSyntax] {
        let bindingSpecifier = varDecl.bindingSpecifier
        let isImmutable = bindingSpecifier.text == "let"
        
        let (initializedVar, normalVar) = extractVariableSyntax(varDecl).separate {
            isImmutable && $0.initializer != nil
        }
        initializedVar.forEach {
            context.diagnose(.immutablePropertyWithInitialValue(bindingSpecifier), node: $0.name)
        }
        
        return normalVar
    }
    
    static func extractVariableSyntax(_ varDecl: VariableDeclSyntax) -> [VariableSyntax] {
        var variables: [VariableSyntax] = []
        var variableNames: [(PatternSyntax, InitializerClauseSyntax?)] = []
        
        for binding in varDecl.bindings {
            variableNames.append((binding.pattern, binding.initializer))
            
            if let type = binding.typeAnnotation {
                variables += variableNames.map {
                    VariableSyntax(name: $0.0, typeAnnotation: type, initializer: $0.1)
                }
                variableNames = []
            }
        }
        
        return variables
    }
}

struct VariableSyntax {
    let name: PatternSyntax
    let typeAnnotation: TypeAnnotationSyntax
    let initializer: InitializerClauseSyntax?
}

extension Array where Element == VariableSyntax {
    func asVariableProperties(rawVal: String?, defaultValue: String?, macroAttached: Bool) -> [VariableProperties] {
        map {
            VariableProperties(
                name: $0.name.trimmedDescription,
                dataType: $0.typeAnnotation.type.unwrappedType.trimmedDescription,
                isOptional: $0.typeAnnotation.type.isOptional,
                rawVal: rawVal,
                defaultValue: defaultValue,
                macroAttached: macroAttached
            )
        }
    }
}

extension Array {
    func separate(_ isIncluded: (Element) throws -> Bool) rethrows -> ([Element], [Element]) {
        var a: [Element] = [], b: [Element] = []
        
        try self.forEach {
            if try isIncluded($0) {
                a.append($0)
            } else {
                b.append($0)
            }
        }
        
        return (a, b)
    }
}
