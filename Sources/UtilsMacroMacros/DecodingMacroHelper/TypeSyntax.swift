import SwiftSyntax

extension AttributeSyntax {
    var isInnerMacro: Bool {
        attributeName.trimmedDescription == "decodedFromString"
    }
}

extension TypeSyntax {
    var isOptional: Bool {
        return self.unwrappedType != self
        
        // 1. Standard shorthand: e.g., `Int?` or `String?`
//        if self.is(OptionalTypeSyntax.self) {
//            return true
//        }
//        
//        // 2. Implicitly unwrapped optional: e.g., `Int!`
//        if self.is(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
//            return true
//        }
//        
//        // 3. Explicit generic syntax: e.g., `Optional<Int>` or `Swift.Optional<Int>`
//        if let identifierType = self.as(IdentifierTypeSyntax.self),
//           identifierType.name.text == "Optional",
//           identifierType.genericArgumentClause?.arguments.count == 1 {
//            return true
//        }
//        
//        if let memberType = self.as(MemberTypeSyntax.self),
//           memberType.name.text == "Optional",
//           memberType.genericArgumentClause?.arguments.count == 1 {
//            return true
//        }
//        
//        return false
    }
    
    /// Extracts the underlying wrapped type if optional, otherwise returns self
    var unwrappedType: TypeSyntax {
        if let optionalType = self.as(OptionalTypeSyntax.self) {
            return optionalType.wrappedType
        }
        if let iuoType = self.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
            return iuoType.wrappedType
        }
        
        // what are this two case below?
        // one is Optional<Datatype> what is another one for
        if let identifierType = self.as(IdentifierTypeSyntax.self),
           identifierType.name.text == "Optional",
           let firstArg = identifierType.genericArgumentClause?.arguments.first?.argument.as(TypeSyntax.self) {
            return firstArg
        }
        if let memberType = self.as(MemberTypeSyntax.self),
           memberType.name.text == "Optional",
           let firstArg = memberType.genericArgumentClause?.arguments.first?.argument.as(TypeSyntax.self) {
            return firstArg
        }
        
        return self
    }
}
