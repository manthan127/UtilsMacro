import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

import SwiftDiagnostics

// add option to enable or disable CodingKeys
public struct AutoDecodableMacro: MemberMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        var (foundInnerMacro, paramsWithMultipleVriables) = (false, false)
        let properties = declaration.memberBlock.members
            .flatMap {
                getParamDetails($0.decl, context: context, foundInnerMacro: &foundInnerMacro, paramsWithMultipleVriables: &paramsWithMultipleVriables)
            }
        
        if !foundInnerMacro {
            context.diagnose(node: Syntax(node),message: .notUsingMacro)
            return []
        }
        
        if paramsWithMultipleVriables {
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
            """
        ] + ["\(raw: decodeLenient())"]
    }
}

extension AutoDecodableMacro {
    /// Collects the decodable properties declared inside the annotated type.
    ///
    /// Looks for `@decodedFromString(...)` on each property to pick up its `name:` and
    /// `defaultValue:` arguments; unannotated properties are returned as-is.
    ///
    /// - Parameter decl: A member declaration to inspect.
    /// - Returns: One ``DecodableProperty`` per stored property, or `nil` if `decl` is not a
    ///   variable declaration.
    static func getParamDetails(
        _ decl: DeclSyntax?,
        context: some MacroExpansionContext, 
        foundInnerMacro: inout Bool,
        paramsWithMultipleVriables: inout Bool
    ) -> [VariableProperties] {
        guard let varDecl = decl?.as(VariableDeclSyntax.self) else { return [] }
        
        let varDetails = getVariableNamesAndType(varDecl)
        if varDetails.isEmpty {return []}
        
        guard let attribute = findInnerMacro(varDecl) else {
            return varDetails.map {
                VariableProperties(name: $0.variableName, dataType: $0.dataType, isOptional: $0.isOptional, rawVal: nil, defaultValue: nil, macroAttached: false)
            }
        }
        
        foundInnerMacro = true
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
        paramsWithMultipleVriables = true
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
    
    /// Expands a declaration like `let a, b: Int` into the individual stored properties it declares.
    ///
    /// - Parameter varDecl: The variable declaration to read.
    /// - Returns: Each declared name paired with its written type.
    static func getVariableNamesAndType(_ varDecl: VariableDeclSyntax) -> [(variableName: String, dataType: String, isOptional: Bool)] {
        let bindings = varDecl.bindings
        var variables: [(String, String, Bool)] = []
        var variableNames: [String] = []
        
        for binding in bindings {
            variableNames.append(binding.pattern.trimmedDescription)
            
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
