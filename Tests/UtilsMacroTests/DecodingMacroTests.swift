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
    var decodeFunc: String {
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
    func makeDecodeFuncLine(name: String, defaultValue: String? = nil)-> String {
        if let defaultValue {
            "self.\(name) = (try? Self.decodeLenient(container: container, forKey: .\(name))) ?? " + defaultValue
        } else {
            "self.\(name) = try Self.decodeLenient(container: container, forKey: .\(name))"
        }
    }
    
    func makeDecodeLine(name: String, type: String)-> String {
        "self.\(name) = try container.decode(\(type).self, forKey: .\(name))"
    }
    
    //    @decodedFromString(???) let e, f, g: String
    //    @decodedFromString(???) let h: Int = 1, i: Int = 2
    //    @decodedFromString(???) let j: Int, k: Int
    //    let d = 5
    func testMacro() throws {
        assertMacroExpansion(
            """
            @autoDecodable
            struct x {
                @decodedFromString(name: "from_ser") let x: Int
                @decodedFromString(defaultValue: 0.55) let y: Double
                @decodedFromString(name: "DefaultAndName", defaultValue: "Default STring") let z: String
                let a,b,c: String
                let d: Double, e: Int, f: Float
            }
            """,
            expandedSource: """
            struct x {
                let x: Int
                let y: Double
                let z: String
                let a,b,c: String
                let d: Double, e: Int, f: Float
            
                enum CodingKeys: String, CodingKey {
                    case x = "from_ser"
                    case y
                    case z = "DefaultAndName"
                    case a
                    case b
                    case c
                    case d
                    case e
                    case f
                }
            
            \(decodeFunc)
            
                init(from decoder: any Decoder) throws {
                    let container = try decoder.container(keyedBy: CodingKeys.self)
                    \(makeDecodeFuncLine(name: "x"))
                    \(makeDecodeFuncLine(name: "y", defaultValue: "0.55"))
                    \(makeDecodeFuncLine(name: "z", defaultValue: "\"Default STring\""))
                    \(makeDecodeLine(name: "a", type: "String"))
                    \(makeDecodeLine(name: "b", type: "String"))
                    \(makeDecodeLine(name: "c", type: "String"))
                    \(makeDecodeLine(name: "d", type: "Double"))
                    \(makeDecodeLine(name: "e", type: "Int"))
                    \(makeDecodeLine(name: "f", type: "Float"))
                }
            }
            """,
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
