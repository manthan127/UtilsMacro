@testable import UtilsMacroMacros
import SwiftSyntaxMacrosGenericTestSupport

infix operator *
extension String {
    static func *(_ lhs: Int, _ rhs: String) -> String {
        Array(repeating: rhs, count: lhs).joined()
    }
}


extension DecodingMacroTests {
    var tabbing: String { "    " }
    var closingBracket: String { tabbing + "}" }
    var newLine: String { "\n" }
    
    func decodeLenient()-> String {
        (2*newLine) +
        tabbing + AutoDecodableMacro.decodeLenient().replacing(newLine, with: newLine + tabbing)
        + newLine + "}"
    }
    
    func makeDecodeLenientLine(name: String, defaultValue: String? = nil)-> String {
        if let defaultValue {
            "self.\(name) = (try? Self.decodeLenient(container: container, forKey: .\(name))) ?? " + defaultValue
        } else {
            "self.\(name) = try Self.decodeLenient(container: container, forKey: .\(name))"
        }
    }
    
    func makeDecodeLine(name: String, type: String, isOptional: Bool = false)-> String {
        let funcName = isOptional ? "decodeIfPresent" : "decode"
        return "self.\(name) = try container.\(funcName)(\(type).self, forKey: .\(name))"
    }
    
    private func makeDeclaration(initialLine: String, content: [String], transform: ((String) -> String) = {$0}) -> String {
        let content = content.flatMap{(2*tabbing) + transform($0) + newLine}
        return tabbing + initialLine + newLine + content + closingBracket
    }
    
    func makeCodingKeysEnum(_ cases: [String]) -> String {
        makeDeclaration(
            initialLine: "enum CodingKeys: String, CodingKey {",
            content: cases
        ) { "case " + $0 }
    }
    func makeCodingKeysEnum(_ cases: String...) -> String {
        makeCodingKeysEnum(cases)
    }
    
    func makeDecoderInit(_ lines: [String]) -> String {
        makeDeclaration(
            initialLine: "init(from decoder: any Decoder) throws {",
            content: ["let container = try decoder.container(keyedBy: CodingKeys.self)"] + lines
        )
    }
    func makeDecoderInit(_ lines: String...) -> String {
        makeDecoderInit(lines)
    }
}


extension DiagnosticSpec {
    init(_ decodingMacroDiagnostic: DecodingMacroDiagnostic, line: Int, column: Int) {
        self.init(
            message: decodingMacroDiagnostic.message,
            line: line, column: column,
            severity: decodingMacroDiagnostic.severity,
            fixIts: decodingMacroDiagnostic.fixes.map{FixItSpec(message: $0.message.message)}
        )
    }
}
