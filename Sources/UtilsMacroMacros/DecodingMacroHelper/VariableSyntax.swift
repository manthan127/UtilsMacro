import SwiftSyntax

struct VariableSyntax {
    let name: PatternSyntax
    let typeAnnotation: TypeAnnotationSyntax
    let initializer: InitializerClauseSyntax?
    
    func make(attributes: AttributeListSyntax, bindingSpecifier: TokenSyntax) -> String {
        "\(attributes)\(bindingSpecifier)\(name)\(typeAnnotation)" + (initializer.map{"\($0)"} ?? "")
    }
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
