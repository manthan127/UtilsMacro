// The Swift Programming Language
// https://docs.swift.org/swift-book

import Foundation

@freestanding(expression)
public macro staticURL(_ value: StaticString) -> URL = #externalMacro(module: "UtilsMacroMacros", type: "StaticURLMacro")

#if canImport(UIKit)
import UIKit

@freestanding(expression)
public macro staticSystemUIImage(_ value: StaticString) -> UIImage = #externalMacro(module: "UtilsMacroMacros", type: "StaticSystemUIImage")

import SwiftUI

@freestanding(expression)
public macro staticSystemImage(_ value: StaticString) -> Image = #externalMacro(module: "UtilsMacroMacros", type: "StaticSystemImage")
#endif


/// A Macro that allows decoding values from strings when an API returns numeric or boolean values as strings instead of their native types.
///
/// This macro only works with types conforming to [`LosslessStringConvertible`](https://developer.apple.com/documentation/swift/losslessstringconvertible), such as `Int`, `Double`, `Bool`, `String`.
///
/// Example:
/// ```swift
/// struct ApiResponse: Decodable {
///     @decodedFromString var id: Int
///     @decodedFromString var price: Double?
/// }
/// ```
@attached(peer)
public macro decodedFromString(name: String? = nil, defaultValue: Any? = nil) = #externalMacro(module: "UtilsMacroMacros", type: "DecodedFromString")

// In your Macro interface target:
@attached(member, names: named(CodingKeys), named(init), named(decodeFuncKeyed))
public macro dable() = #externalMacro(
    module: "UtilsMacroMacros",
    type: "TableMacro"
)
