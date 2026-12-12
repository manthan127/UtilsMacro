// The Swift Programming Language
// https://docs.swift.org/swift-book

import Foundation

/// Creates a `URL` from a string literal, validating it at compile time.
///
/// Pass a string literal containing an absolute URL. The literal is checked while the code is
/// compiled, so a typo becomes a build error rather than a runtime `nil`.
///
/// ```swift
/// let endpoint = #staticURL("https://api.example.com/v1")
/// ```
///
/// - Parameter value: An absolute URL literal.
/// - Returns: The parsed `URL`.
@freestanding(expression)
public macro staticURL(_ value: StaticString) -> URL = #externalMacro(module: "UtilsMacroMacros", type: "StaticURLMacro")

#if canImport(UIKit)
import UIKit

/// Creates a `UIImage` for an SF Symbol name, checking that the symbol exists at compile time.
///
/// ```swift
/// let icon = #staticSystemUIImage("chevron.left")
/// ```
///
/// - Parameter value: An SF Symbol name.
/// - Returns: The system image.
@freestanding(expression)
public macro staticSystemUIImage(_ value: StaticString) -> UIImage = #externalMacro(module: "UtilsMacroMacros", type: "StaticSystemUIImageMacro")

import SwiftUI

/// Creates a SwiftUI `Image` for an SF Symbol name, checking that the symbol exists at compile time.
///
/// ```swift
/// let icon = #staticSystemImage("chevron.left")
/// ```
///
/// - Parameter value: An SF Symbol name.
/// - Returns: The system image.
@freestanding(expression)
public macro staticSystemImage(_ value: StaticString) -> Image = #externalMacro(module: "UtilsMacroMacros", type: "StaticSystemImageMacro")
#endif

#if canImport(SwiftUI)
import SwiftUI

@freestanding(expression)
public macro staticHexColor(_ value: StaticString) -> Color = #externalMacro(module: "UtilsMacroMacros", type: "StaticHexColorMacro")
#endif


/// Marks a property as decodable from a string when the API returns numbers or booleans as text.
///
/// On its own this macro generates nothing. It is read by ``autoDecodable()``, which routes marked
/// properties through a lenient decoder. Works with any type conforming to
/// [`LosslessStringConvertible`](https://developer.apple.com/documentation/swift/losslessstringconvertible),
/// such as `Int`, `Double`, `Bool` and `String`.
///
/// ```swift
/// @autoDecodable
/// struct ApiResponse: Decodable {
///     @decodedFromString var id: Int
///     @decodedFromString(defaultValue: 0) var price: Double?
///     @decodedFromString(name: "is_active") var isActive: Bool
/// }
/// ```
///
/// - Parameters:
///   - name: The JSON key to decode from, when it differs from the property name.
///   - defaultValue: An expression to use when decoding fails, instead of throwing.
@attached(peer)
public macro decodedFromString(name: String? = nil, defaultValue: Any? = nil) = #externalMacro(module: "UtilsMacroMacros", type: "DecodedFromStringMacro")

/// Generates `Decodable` conformance for a struct, including lenient string decoding.
///
/// Applying `@autoDecodable` to a struct generates three members:
/// - a `CodingKeys` enum derived from the stored properties, using `@decodedFromString(name:)` for
///   custom keys,
/// - a static `decodeLenient` helper that retries a failed decode by reading the value as a
///   `String` and converting it to the expected type,
/// - `init(from:)`, which decodes every stored property and uses `decodeLenient` for properties
///   marked with ``decodedFromString(name:defaultValue:)``.
///
/// ```swift
/// @autoDecodable
/// struct ApiResponse: Decodable {
///     @decodedFromString(name: "user_id") let id: Int
///     @decodedFromString(defaultValue: 0) let retries: Int
///     let name: String
/// }
/// ```
///
/// This lets the example decode values such as `{"user_id": "123", "retries": "3", "name": "Sam"}`
/// without a hand-written initializer.
///
/// might need need to write your own inits or use macro for creating inits
/// might need to use `init macro`](https://github.com/gohanlon/swift-memberwise-init-macro) or similar macro to create init of your struct/class
///
@attached(member, names: named(CodingKeys), named(init), named(decodeLenient))
public macro autoDecodable() = #externalMacro(
    module: "UtilsMacroMacros",
    type: "AutoDecodableMacro"
)
