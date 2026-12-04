import Foundation

/// Errors reported by this package's macros.
///
/// The raw value is surfaced verbatim as the compile-time diagnostic, and `description` mirrors it
enum UtilsMacroError: Error, CustomStringConvertible {
    /// The macro's first argument was missing or was not a plain string literal.
    case notAStringLiteral
    case invalidURL
    case invalidImageName
    case invalidHexColor
    
    public var description: String {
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
}
