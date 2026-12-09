import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

import SwiftDiagnostics

struct Flags {
    var foundInnerMacro = false
    var paramsWithMultipleVariables = false
}

// add option to enable or disable CodingKeys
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
            context.diagnose(node: node, message: .notUsingMacro)
            return []
        }
        
        if flags.paramsWithMultipleVariables {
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
        if varDetails.isEmpty {return []}
        
        guard let attribute = findInnerMacro(varDecl) else {
            return varDetails.map {
                VariableProperties(name: $0.variableName, dataType: $0.dataType, isOptional: $0.isOptional, rawVal: nil, defaultValue: nil, macroAttached: false)
            }
        }
        
        flags.foundInnerMacro = true
        let (name, defaultValue) = getMacroInputs(attribute: attribute)
        
        if varDetails.count == 1 {
            let varDetail = varDetails.first!
            return [
                VariableProperties(name: varDetail.variableName, dataType: varDetail.dataType, isOptional: varDetail.isOptional, rawVal: name, defaultValue: defaultValue, macroAttached: true)
            ]
        }
        
        // many variable
        if (name == nil && defaultValue == nil) { // no value in params
            return varDetails.map {
                VariableProperties(name: $0.variableName, dataType: $0.dataType, isOptional: $0.isOptional, rawVal: nil, defaultValue: nil, macroAttached: true)
            }
        }
        
        // there is value in parameter
        // macro is not supporting parameter with multiple variables at once right now
        context.diagnose(node: Syntax(attribute), message: .multipleVariables)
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
    ) -> [(variableName: String, dataType: String, isOptional: Bool)] {
        let bindingSpecifier = varDecl.bindingSpecifier
        let isImmutable = bindingSpecifier.text == "let"
        
        let bindings = varDecl.bindings
        var variables: [(String, String, Bool)] = []
        var variableNames: [String] = []
        
        for binding in bindings {
            variableNames.append(binding.pattern.trimmedDescription)
            if isImmutable, let _ = binding.initializer {
                variableNames.removeLast()
                context.diagnose(node: binding.pattern, message: .immutablePropertyWithInitialValue(bindingSpecifier))
            }
            
            if let type = binding.typeAnnotation?.type {
                variables += variableNames.map {
                    ($0, type.unwrappedType.trimmedDescription, type.isOptional)
                }
                variableNames = []
            }
        }
        
        return variables
    }
}
