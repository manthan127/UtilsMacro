extension AutoDecodableMacro {
    static func decodeLenient() -> String {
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
}
