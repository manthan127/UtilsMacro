import UtilsMacro

protocol TestDecodable: Decodable, Equatable, Hashable {
    init(x: V)
    associatedtype V: Equatable, Decodable
    var x: V {get}
}

@autoDecodable
struct DecodingStruct: TestDecodable {
    init(x: Int) { self.x = x }
    
    @decodedFromString var x: Int
}

@autoDecodable
struct DecodingDefaultStruct: TestDecodable {
    init(x: Int) { self.x = x }
    
    @decodedFromString(defaultValue: 777) var x: Int
}

// optional decoding is interesting
// case without our macro:-
// let's say your encoded data has string as value and if you write Int? it will throw error instead of setting nil
// (in order to not throw error there must be int or there shouldn't be anything)
@autoDecodable
struct DecodingOptionalStruct: TestDecodable {
    init(x: Int?) { self.x = x }
    
    @decodedFromString
    var x: Int?
}
