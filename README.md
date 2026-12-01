This is project is mainly used to try out macros implimentation
Limits right now: 
1. can not write macro for plateform specific framework like ios(UIKit)(I was unable to find any way to do so)
2. we can test macro for code after expansion of macro but can not run the test on the expeanded code


*Document below need to be updated*
### DecodedFromString

Use it when an API returns numeric or boolean values as strings, but your data model expects the real typed value.

**Use case:** Decode APIs that return numeric or boolean values as strings without writing custom initializers or extra computed properties.

It supports types that conform to `OptionalStringConvertibleProtocol`, including `Int`, `Double`, `Bool`, `String`, and their optional variants.

Example:

```swift
struct ApiResponse: Decodable {
    @DecodedFromString var id: Int
    @DecodedFromString var price: Double?
    @DecodedFromString var isActive: Bool
}
```

This lets your model decode values like `"123"`, `"19.99"`, or `"true"` seamlessly.
