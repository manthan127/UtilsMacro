import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

// Macro implementations build for the host, so the corresponding module is not available when cross-compiling.
// Cross-compiled tests may still make use of the macro itself in end-to-end tests.
#if canImport(UtilsMacroMacros)
@testable import UtilsMacroMacros

final class UtilsMacroTests: XCTestCase {
    private let macros: [String: Macro.Type] = [
        "staticURL": StaticURLMacro.self
    ]
    
    func testValidURLExpandsCorrectly() {
        assertMacroExpansion(
            #"#staticURL("https://swift.org")"#,
            expandedSource: #"Foundation.URL(string: "https://swift.org")!"#,
            macros: macros
        )
    }

    func testInvalidURLThrowsError() {
        let input = #"#staticURL("https://example.com invalid text")"#
        assertMacroExpansion(
            input,
            expandedSource: input,
            diagnostics: [
                DiagnosticSpec(message: UtilsMacroError.invalidURL.description, line: 1, column: 1)
            ],
            macros: macros
        )
    }

    func testNotAStringLiteral() {
        let input = "#staticURL(123)"
        assertMacroExpansion(
            input,
            expandedSource: input,
            diagnostics: [
                DiagnosticSpec(message: UtilsMacroError.notAStringLiteral.description, line: 1, column: 1)
            ],
            macros: macros
        )
    }
}

#if os(iOS)
import UIKit
import SwiftUI
extension UtilsMacroTests {
    private let uikitMacros: [String: Macro.Type] = [
        "staticSystemUIImage": StaticSystemUIImageMacro.self,
        "staticSystemImage" : StaticSystemImageMacro.self
    ]
    
    func testChevronUIKit() {
        assertMacroExpansion(
            #"#staticSystemUIImage("chevron.left")"#,
            expandedSource: #"UIKit.UIImage(systemName: "chevron.left")"#,
            macros: uikitMacros
        )
    }
    
    func testChevron() {
        assertMacroExpansion(
            #"#staticSystemImage("chevron.left")"#,
            expandedSource: #"SwiftUI.Image(systemName: "chevron.left")"#,
            macros: uikitMacros
        )
    }
}
#endif

#endif
