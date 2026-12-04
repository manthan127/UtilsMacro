import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

#if canImport(UtilsMacroMacros) && canImport(SwiftUI)
@testable import UtilsMacroMacros
import SwiftUI

final class SwiftUIMacroTests: XCTestCase {
    private let macros: [String: Macro.Type] = [
        "staticHexColor": StaticHexColorMacro.self,
    ]
    
    func testHexExpansion() {
        assertMacroExpansion(
            "#staticHexColor(\"FF0000\")",
            expandedSource: "Color(.sRGB, red: 255.0 / 255, green: 0.0 / 255, blue: 0.0 / 255, opacity: 255.0 / 255)",
            macros: macros
        )
    }
    
    func testHexExpansion2() {
        assertMacroExpansion(
            "#staticHexColor(\"#FF0000\")",
            expandedSource: "Color(.sRGB, red: 255.0 / 255, green: 0.0 / 255, blue: 0.0 / 255, opacity: 255.0 / 255)",
            macros: macros
        )
    }
    
    func testHexExpansionWithDollar() {
        let input = #"#staticHexColor("$FF0000")"#
        assertMacroExpansion(
            input,
            expandedSource: input,
            diagnostics: [
                DiagnosticSpec(message: UtilsMacroError.invalidHexColor.description, line: 1, column: 1)
            ],
            macros: macros
        )
    }
}
#endif
