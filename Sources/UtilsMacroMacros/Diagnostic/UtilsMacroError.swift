import Foundation
import SwiftDiagnostics

let diagnosticDomain = "UtilsMacro"
let innerMacroStr = "decodedFromString"

enum UtilsMacroError: String, Error, DiagnosticMessage {
    /// The macro's first argument was missing or was not a plain string literal.
    case notAStringLiteral
    case invalidURL
    case invalidImageName
    case invalidHexColor
    
    public var message: String {
        switch self {
        case .notAStringLiteral:
            "Argument is not a string literal"
        case .invalidURL:
            "Argument is not a valid URL"
        case .invalidImageName:
            "Image with given name does not exist"
        case .invalidHexColor:
            "Argument is not a valid hex color"
        }
    }
    
    var diagnosticID: MessageID {
        MessageID(domain: diagnosticDomain, id: rawValue)
    }
    
    var severity: DiagnosticSeverity { .error }
}
