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
        
        guard let attribute = findInnerMacro(varDecl.attributes) else {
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
    static func findInnerMacro(_ attributes: AttributeListSyntax) -> AttributeSyntax? {
        for attr in attributes {
            if let attribute = attr.as(AttributeSyntax.self),
               attribute.isInnerMacro {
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
        
        return variables + variableNames.compactMap {
            if let initializer = $0.1, // invalid swift if this fails
               let type = getType(initializer: initializer.value) {
                VariableSyntax(name: $0.0, typeAnnotation: type, initializer: $0.1)
            } else {
                nil
            }
        }
    }
    
    static func getType(initializer: ExprSyntax) -> TypeAnnotationSyntax? {
        guard let type = getTypeString(initializer) else { return nil }
        return TypeAnnotationSyntax(type: TypeSyntax(stringLiteral: type))
    }
    
    static func getTypeString(_ expr: ExprSyntax) -> String? {
        if let d = expr.as(DictionaryExprSyntax.self) {
            if case .elements(let dictionaryElementListSyntax) = d.content, let f = dictionaryElementListSyntax.first,
               let key = getTypeString(f.key), let value = getTypeString(f.value) {
                return "[ \(key) : \(value) ]"
            }
        }
        if let a = expr.as(ArrayExprSyntax.self) {
            if let f = a.elements.first?.expression, let elemenType = getTypeString(f) {
                return "[\(elemenType)]"
            }
        }
        
        return switch expr.kind {
        case .booleanLiteralExpr: "Bool"
        case .floatLiteralExpr  : "Double"
        case .integerLiteralExpr: "Int"
        case .stringLiteralExpr : "String"
            // might need need extra cases for different way to declare string such as "<content>", """<content>""", #"<content>"#, etc...
        default: nil // function call or something so can't do any thing on macro side to know anything about data type
        }
    }
}
