# UtilsMacro

This project is mainly used to try out macro implementations.

Limits right now:
1. Cannot write a macro for platform-specific frameworks like iOS/UIKit (I was unable to find any way to do so).
2. We can test a macro's expanded code, but cannot run tests against the expanded code.

## Macros

### autoDecodable

Generates `Decodable` conformance for a struct, including lenient decoding of values that arrive as strings.

Applying `@autoDecodable` generates:

- `CodingKeys`, derived from the stored properties, honoring `@decodedFromString(name:)` for custom keys.
- A static `decodeLenient` helper that retries a failed decode by reading the value as a `String` and converting it to the expected type.
- `init(from:)`, which decodes every stored property and uses `decodeLenient` for properties marked with `@decodedFromString`.

```swift
@autoDecodable
struct ApiResponse: Decodable {
    @decodedFromString(name: "user_id") let id: Int
    @decodedFromString(defaultValue: 0) let retries: Int
    let name: String
}
```

This lets the example decode values like `{"user_id": "123", "retries": "3", "name": "Sam"}` without a hand-written initializer.

### decodedFromString

Marks a property as decodable from a string when the API returns numbers or booleans as text.

On its own the macro generates nothing; it is read by `@autoDecodable`, which routes marked properties through `decodeLenient`. It works with any type conforming to [`LosslessStringConvertible`](https://developer.apple.com/documentation/swift/losslessstringconvertible), such as `Int`, `Double`, `Bool`, and `String`.

```swift
@autoDecodable
struct ApiResponse: Decodable {
    @decodedFromString var id: Int
    @decodedFromString(defaultValue: 0) var price: Double?
    @decodedFromString(name: "is_active") var isActive: Bool
}
```

- `name:` overrides the JSON key when it differs from the property name.
- `defaultValue:` supplies a fallback expression instead of throwing when decoding fails.

This lets your model decode values like `"123"`, `"19.99"`, or `"true"` seamlessly.

### staticURL

Creates a `URL` from a string literal, validating it at compile time. An invalid URL becomes a build error instead of a runtime `nil`.

```swift
let endpoint = #staticURL("https://api.example.com/v1")
```

### staticSystemUIImage

Creates a `UIImage` for an SF Symbol name, checking that the symbol exists at compile time. Available on iOS.

```swift
let icon = #staticSystemUIImage("chevron.left")
```

### staticSystemImage

Creates a SwiftUI `Image` for an SF Symbol name, checking that the symbol exists at compile time. Available on iOS.

```swift
let icon = #staticSystemImage("chevron.left")
```

### staticHexColor

Creates a SwiftUI `Color` from a hexadecimal string literal, validating it at compile time. Accepts a 6-digit `RRGGBB` or 8-digit `RRGGBBAA` value, with an optional leading `#`. An invalid hex value becomes a build error.

```swift
let tint = #staticHexColor("#FF9500")
let translucent = #staticHexColor("FF950080")
```
