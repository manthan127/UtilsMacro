#if canImport(UtilsMacroMacros) && canImport(UIKit)
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

import UtilsMacroMacros
import UIKit
import SwiftUI

final class UIKitMacroTests: XCTestCase {
    private let macros: [String: Macro.Type] = [
        "staticSystemUIImage": StaticSystemUIImageMacro.self,
        "staticSystemImage" : StaticSystemImageMacro.self
    ]
    
    func testChevronUIKit() {
        assertMacroExpansion(
            #"#staticSystemUIImage("chevron.left")"#,
            expandedSource: #"UIKit.UIImage(systemName: "chevron.left")"#,
            macros: macros
        )
    }
    
    func testChevronUIKitInvalid() {
        let input = #"#staticSystemUIImage("invalid name")"#
        assertMacroExpansion(
            input,
            expandedSource: input,
            diagnostics: [
                DiagnosticSpec(message: UtilsMacroError.invalidImageName.description, line: 1, column: 1)
            ],
            macros: macros
        )
    }
    
    func testChevron() {
        assertMacroExpansion(
            #"#staticSystemImage("chevron.left")"#,
            expandedSource: #"SwiftUI.Image(systemName: "chevron.left")"#,
            macros: macros
        )
    }
    
    func testChevronInvalid() {
        let input = #"#staticSystemImage("invalid name")"#
        assertMacroExpansion(
            input,
            expandedSource: input,
            diagnostics: [
                DiagnosticSpec(message: UtilsMacroError.invalidImageName.description, line: 1, column: 1)
            ],
            macros: macros
        )
    }
}
#endif
