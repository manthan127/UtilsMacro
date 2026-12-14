import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

// Macro implementations build for the host, so the corresponding module is not available when cross-compiling. Cross-compiled tests may still make use of the macro itself in end-to-end tests.
#if canImport(UtilsMacroMacros)
@testable import UtilsMacroMacros

let testMacros: [String: Macro.Type] = [
    "autoDecodable": AutoDecodableMacro.self,
    "decodedFromString": DecodedFromStringMacro.self
]

final class DecodingMacroTests: XCTestCase {
    func makeDecodeLenientLineExpansion(_ arr: [(String, String?)]) -> [String] {
        arr.map { makeDecodeLenientLine(name: $0, defaultValue: $1) }
    }
    
    func makeDecodeLineExpansion(_ arr: [(String, String)]) -> [String] {
        arr.map { makeDecodeLine(name: $0, type: $1) }
    }
    
    func peerDiagnosticSpec(line: Int, column: Int) -> DiagnosticSpec {
        DiagnosticSpec(message: "peer macro can only be applied to a single variable", line: line, column: column)
    }
    
    //    let d = 5
    func testMacro() throws {
        assertMacroExpansion(
            """
            @autoDecodable
            struct x {
                @decodedFromString(name: "from_ser") let x: Int
                @decodedFromString(defaultValue: 0.55) let y: Double
                @decodedFromString(name: "DefaultAndName", defaultValue: "Default STring") let z: String
                @decodedFromString let p, q: Int
                @decodedFromString let r: Double, s: String
            
                let a,b,c: String
                let d: Double, e: Int, f: Float
            }
            """,
            expandedSource: """
            struct x {
                let x: Int
                let y: Double
                let z: String
                let p, q: Int
                let r: Double, s: String
            
                let a,b,c: String
                let d: Double, e: Int, f: Float
            
            \(makeCodingKeysEnum(
                "x = \"from_ser\"", "y", "z = \"DefaultAndName\"",
                "p", "q", "r", "s", "a", "b", "c", "d", "e", "f"
            ))
            
            \(makeDecoderInit(
                makeDecodeLenientLineExpansion([
                    ("x", nil), ("y", "0.55"), ("z", "\"Default STring\""),
                    ("p", nil), ("q", nil), ("r", nil), ("s", nil)
                ]) +
                makeDecodeLineExpansion([
                    ("a", "String"),
                    ("b", "String"),
                    ("c", "String"),
                    ("d", "Double"),
                    ("e", "Int"),
                    ("f", "Float"),
                ])
            ))
            """ + 
            decodeLenient(),
            diagnostics: [
                peerDiagnosticSpec(line: 6, column: 5),
                peerDiagnosticSpec(line: 7, column: 5)
            ],
            macros: testMacros
        )
    }
    // TODO: needs diagnostics in test but not having same problem in executable client
    func testMultipleVariable() {
        let varNames = ["p", "q", "r", "s"]
        assertMacroExpansion(
            """
            @autoDecodable
            struct x2 {
                @decodedFromString let p, q: Int
                @decodedFromString let r: Double, s: String
            }
            """,
            expandedSource: """
            struct x2 {
                let p, q: Int
                let r: Double, s: String
            
            \(makeCodingKeysEnum(varNames))
            
            \(makeDecoderInit(varNames.map{makeDecodeLenientLine(name: $0)}))
            """ + 
            decodeLenient(),
            diagnostics: [
                peerDiagnosticSpec(line: 3, column: 5),
                peerDiagnosticSpec(line: 4, column: 5)
            ],
            macros: testMacros
        )
    }
    
    func testParameterWithMultipleVariable() throws {
        try assertMacroExpansion(
            """
            @autoDecodable
            struct x2 {
                @decodedFromString(name: "stup") let a, b: Int
                @decodedFromString() let c: Double, d: String
                @decodedFromString(name: "stup5") var e: Double, f: Int = 5
            }
            """,
            expandedSource: """
            struct x2 {
                let a, b: Int
                let c: Double, d: String
                var e: Double, f: Int = 5
            }
            """,
            diagnostics: [
                peerDiagnosticSpec(line: 3, column: 5),
                peerDiagnosticSpec(line: 4, column: 5),
                peerDiagnosticSpec(line: 5, column: 5),
                DiagnosticSpec(
                    .multipleVariables(VariableDeclSyntax("@decodedFromString(name: \"stup\") let a, b: Int")),
                    line: 3, column: 5
                ),
                DiagnosticSpec(
                    .multipleVariables(VariableDeclSyntax("@decodedFromString(name: \"stup5\") var e: Double, f: Int = 5")),
                    line: 5, column: 5
                ),
            ],
            macros: testMacros
        )
    }
    
    func testParameterWithoutUsingInnerMacro() {
        let input = """
            struct x2 {
                let a, b: Int
                let c: Double, d: String
            }
            """
        assertMacroExpansion(
            "@autoDecodable " + input,
            expandedSource: input,
            diagnostics: [
                DiagnosticSpec(message: DecodingMacroDiagnostic.notUsingMacro.message, line: 1, column: 1, severity: .warning),
            ],
            macros: testMacros
        )
    }
    
    // Int?, Optional<Int>, Int! ...
    func testOptionals() {
        assertMacroExpansion(
            """
            @autoDecodable
            struct x2 {
                @decodedFromString let a: Int?
                let b: Double?
            
                @decodedFromString let c, d: String?
                @decodedFromString let e: Double?, f: Int?
            
                let g, h: Int?
                let i: Int?, j: Float?
            }
            """,
            expandedSource: """
            struct x2 {
                let a: Int?
                let b: Double?
            
                let c, d: String?
                let e: Double?, f: Int?
            
                let g, h: Int?
                let i: Int?, j: Float?
            
            \(makeCodingKeysEnum("a", "b", "c", "d", "e", "f", "g", "h", "i", "j"))
            
            \(makeDecoderInit([
                makeDecodeLenientLine(name: "a", defaultValue: "nil"),
                makeDecodeLine(name: "b", type: "Double", isOptional: true)
            ] +
            makeDecodeLenientLineExpansion([ ("c", "nil"), ("d", "nil"), ("e", "nil"), ("f", "nil")]) +
            [
                makeDecodeLine(name: "g", type: "Int", isOptional: true),
                makeDecodeLine(name: "h", type: "Int", isOptional: true),
                makeDecodeLine(name: "i", type: "Int", isOptional: true),
                makeDecodeLine(name: "j", type: "Float", isOptional: true),
            ]))
            """ +
            decodeLenient(),
            diagnostics: [
                peerDiagnosticSpec(line: 6, column: 5),
                peerDiagnosticSpec(line: 7, column: 5),
            ],
            macros: testMacros
        )
    }
    
    func testDeclareWithInitialValue() {
        assertMacroExpansion(
            """
            @autoDecodable
            struct FailingCases: Decodable {
                let a: Int = 5
                var b: Int = 10
                @decodedFromString let c: Int = 5
                @decodedFromString var d: Int
            
                let x: Double = 2, y: String = "", z: Int
                @decodedFromString let p: Double = 2, q: String, r: Int = 0
                
                @decodedFromString var s = "Str"
                @decodedFromString let t = 6.28
                
                var u = "Str2", v = [1,2,3,4]
                let w = "3"
            }
            """,
            expandedSource: """
            struct FailingCases: Decodable {
                let a: Int = 5
                var b: Int = 10
                let c: Int = 5
                var d: Int
            
                let x: Double = 2, y: String = "", z: Int
                let p: Double = 2, q: String, r: Int = 0
                
                var s = "Str"
                let t = 6.28
                
                var u = "Str2", v = [1,2,3,4]
                let w = "3"
            
            \(makeCodingKeysEnum("b", "d", "z", "q", "s", "u", "v"))
            
            \(makeDecoderInit(
                makeDecodeLine(name: "b", type: "Int"),
                makeDecodeLenientLine(name: "d"),
                makeDecodeLine(name: "z", type: "Int"),
                makeDecodeLenientLine(name: "q"),
                makeDecodeLenientLine(name: "s"),
                makeDecodeLine(name: "u", type: "String"),
                makeDecodeLine(name: "v", type: "[Int]")
            ))
            """ + decodeLenient(),
            diagnostics: [
                peerDiagnosticSpec(line: 9, column: 5),
                DiagnosticSpec(.immutablePropertyWithInitialValue(TokenSyntax(stringLiteral: "a")), line: 3, column: 9),
                DiagnosticSpec(.immutablePropertyWithInitialValue(TokenSyntax(stringLiteral: "c")), line: 5, column: 28),
                
                DiagnosticSpec(.immutablePropertyWithInitialValue(TokenSyntax(stringLiteral: "x")), line: 8, column: 9),
                DiagnosticSpec(.immutablePropertyWithInitialValue(TokenSyntax(stringLiteral: "y")), line: 8, column: 24),
//                DiagnosticSpec(.immutablePropertyWithInitialValue(TokenSyntax(stringLiteral: "z")), line: 6, column: 40),
                
                DiagnosticSpec(.immutablePropertyWithInitialValue(TokenSyntax(stringLiteral: "p")), line: 9, column: 28),
                DiagnosticSpec(.immutablePropertyWithInitialValue(TokenSyntax(stringLiteral: "r")), line: 9, column: 54),
                
                DiagnosticSpec(.immutablePropertyWithInitialValue(TokenSyntax(stringLiteral: "t")), line: 12, column: 28),
                DiagnosticSpec(.immutablePropertyWithInitialValue(TokenSyntax(stringLiteral: "w")), line: 15, column: 9),
            ],
            macros: testMacros
        )
    }
}

#else
final class DecodingMacroTests: XCTestCase {
    func testMacro() throws {
        throw XCTSkip("unable to run tests")
    }
}
#endif
