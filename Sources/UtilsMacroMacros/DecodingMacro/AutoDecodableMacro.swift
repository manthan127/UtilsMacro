import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// What the macro needs to know about a single stored property in order to decode it.
///
/// Values are built by ``AutoDecodableMacro/getParamDetails(_:)`` and then rendered into the
/// generated `CodingKeys` enum and `init(from:)` body through ``makeCase`` and
/// ``makeDecodingLine``.
struct DecodableProperty {
    /// The property name as written in the source.
    let name: String
    /// The property's written type, e.g. `Int` or `String`.
    let dataType: String
    
    /// The JSON key to decode from, when it differs from ``name``.
    let rawVal: String?
    /// The expression to fall back to when decoding fails, when the property has one.
    let defaultValue: String?
    /// Whether the property was annotated with `@decodedFromString`.
    let fromString: Bool
    
    /// The property's `CodingKeys` case, including a custom string value when present.
    var makeCase: String {
        if let rawVal {
            "case " + name + " = \"\(rawVal)\""
        } else {
            "case " + name
        }
    }
    
    /// The line inside the generated `init(from:)` that decodes this property.
    ///
    /// `@decodedFromString` properties go through the generated ``AutoDecodableMacro/decodeLenient()``
    /// helper, substituting ``defaultValue`` when decoding fails and one was supplied. All other
    /// properties are decoded normally with `KeyedDecodingContainer.decode(_:forKey:)`.
    var makeDecodingLine: String {
        if fromString {
            var def = "", tryStr = "try"
            if let defaultValue {
                tryStr = "(" + tryStr + "?"
                def = ") ?? \(defaultValue)"
            }
            return "self.\(name) = \(tryStr) Self.decodeLenient(container: container, forKey: .\(name))" + def
        }
        
        return "self.\(name) = try container.decode(\(dataType).self, forKey: .\(name))"
    }
}

extension Array where Element == DecodableProperty {
    /// Renders one string property of every element, separated by newlines.
    ///
    /// Used to turn the collected ``DecodableProperty`` values into the bodies of the generated
    /// declarations.
    ///
    /// - Parameter keyPath: The string property to read from each element.
    func joinedMap(_ keyPath: KeyPath<DecodableProperty, String>) -> String {
        map { $0[keyPath: keyPath] }
            .joined(separator: "\n")
    }
}

/// The implementation behind the `@autoDecodable` macro.
///
/// For the annotated struct it generates:
/// 1. a `CodingKeys` enum, honoring the `name:` argument of any `@decodedFromString` property,
/// 2. a static ``decodeLenient()`` helper, and
/// 3. `init(from:)`, which decodes every stored property and routes `@decodedFromString` ones
///    through ``decodeLenient()`` so that numbers and booleans delivered as strings still decode
///    into their real types.
struct AutoDecodableMacro: MemberMacro {
    /// The source of the generated helper that first decodes `Value` normally, then retries the
    /// value as a `String` and initializes `Value` from it.
    ///
    /// - Returns: A declaration for `decodeLenient(container:forKey:)`.
    static func decodeLenient() -> DeclSyntax {
            """
            static func decodeLenient<Value: Decodable & LosslessStringConvertible, C: CodingKey>(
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
        let properties = try declaration.memberBlock.members
            .compactMap {
                try getParamDetails($0.decl)
            }
            .flatMap { $0 }
        
        return [
            """
            enum CodingKeys: String, CodingKey {
            \(raw: properties.joinedMap(\.makeCase))
            }
            """,
            decodeLenient(),
            """
            init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                \(raw: properties.joinedMap(\.makeDecodingLine))
            }
            """
        ]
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
    static func getParamDetails(_ decl: DeclSyntax?) throws -> [DecodableProperty]? {
        guard let varDecl = decl?.as(VariableDeclSyntax.self) else { return nil }
        
        let varDetails = getVariableNamesAndType(varDecl)
        
        if let attribute = findInnerMacro(varDecl) {
            let (name, defaultValue) = getMacroInputs(attribute: attribute)
            let varDetail = varDetails.first!
            return [
                DecodableProperty(name: varDetail.variableName, dataType: varDetail.dataType, rawVal: name, defaultValue: defaultValue, fromString: true)
            ]
        }
        
        return varDetails.map {
            DecodableProperty(name: $0.variableName, dataType: $0.dataType, rawVal: nil, defaultValue: nil, fromString: false)
        }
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
    
    /// Reads the `name:` and `defaultValue:` arguments of a `@decodedFromString` attribute.
    ///
    /// - Returns: The custom JSON key (unquoted) and the default value's source text, each `nil`
    ///   when not supplied.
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
    
    /// Expands a declaration like `let a, b: Int` into the individual stored properties it declares.
    ///
    /// - Parameter varDecl: The variable declaration to read.
    /// - Returns: Each declared name paired with its written type.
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
