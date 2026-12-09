import UtilsMacro
import Foundation

extension Encodable {
    func jsonEncoded() throws -> Data {
        try JSONEncoder().encode(self)
    }
    func decodeTo<T: Decodable>(_ type: T.Type) throws -> T {
        try JSONDecoder().decode(type.self, from: self.jsonEncoded())
    }
}

struct EmptyEncodable: Encodable {}

// creating init from `@autoDecodable` means the default init will be lost
//@autoDecodable
struct NilEncodable: Encodable {
    @decodedFromString var x: Int? = nil
}

//@autoDecodable
struct EncodingStringStruct: Encodable {
    @decodedFromString var x: String
}

//@autoDecodable
struct EncodingStruct: Encodable {
    @decodedFromString var x: Int
}

struct NilEncodable_: Encodable {
    var x: Int? = nil
}

struct EncodingStringStruct_: Encodable {
    var x: String
}

struct EncodingStruct_: Encodable {
    var x: Int
}
