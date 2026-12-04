/// What the macro needs to know about a single stored property in order to decode it.
///
/// Values are built by ``AutoDecodableMacro/getParamDetails(_:)`` and then rendered into the
/// generated `CodingKeys` enum and `init(from:)` body through ``makeCase`` and
/// ``makeDecodingLine``.
struct VariableProperties {
    /// The property name as written in the source.
    let name: String
    /// The property's written type, e.g. `Int` or `String`.
    let dataType: String
    let isOptional: Bool
    
    /// The JSON key to decode from, when it differs from ``name``.
    let rawVal: String?
    let defaultValue: String?
    let macroAttached: Bool
    
    
    var makeCase: String {
        if let rawVal {
            "case " + name + " = \"\(rawVal)\""
        } else {
            "case " + name
        }
    }
    
    var makeDecodingLine: String {
        if macroAttached {
            let trailingPart: String , tryStr: String
            
            if isOptional {
                tryStr = "(try?"
                if let defaultValue {
                    trailingPart = ") ?? \(defaultValue)"
                } else {
                    trailingPart = ") ?? nil"
                }
            } else {
                if let defaultValue {
                    tryStr = "(try?"
                    trailingPart = ") ?? \(defaultValue)"
                } else {
                    tryStr = "try"
                    trailingPart = ""
                }
            }
            
            return "self.\(name) = \(tryStr) Self.decodeLenient(container: container, forKey: .\(name))" + trailingPart
        }
        
        let funcName = isOptional ? "decodeIfPresent" : "decode"
        return "self.\(name) = try container.\(funcName)(\(dataType).self, forKey: .\(name))"
    }
}

extension Array where Element == VariableProperties {
    func joinedMap(_ keyPath: KeyPath<VariableProperties, String>) -> String {
        map { $0[keyPath: keyPath] }
            .joined(separator: "\n")
    }
}
