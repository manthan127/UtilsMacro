import UtilsMacro

var fail = 0

fileprivate func XCTAssertEqual<T>(
    _ expression1: @autoclosure () throws -> T,
    _ expression2: @autoclosure () throws -> T,
    //    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath,
    line: UInt = #line
) where T : Equatable {
    let location = "[\(file):\(line)]"
    do {
        let a = try expression1()
        let b = try expression2()
        if a != b {
            fail += 1
            print("\(location). \(a) != \(b)")
        }
    } catch {
        fail += 1
        print("\(location). thrown error \(error)")
    }
}

fileprivate func XCTAssertThrowsError<T>(
    _ expression: @autoclosure () throws -> T,
    //    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath, line: UInt = #line
    //    _ errorHandler: (_ error: any Error) -> Void = { _ in }
) {
    do {
        _ = try expression()
        fail += 1
        print("[\(file):\(line)]. errors were not thrown and that's problem")
    } catch {
        return
    }
}

fileprivate func test<E: Encodable, T: TestDecodable>(_ i: E, _ type: T.Type, val: T.V) throws {
    XCTAssertEqual(try i.decodeTo(T.self), T.init(x: val))
}

fileprivate func testThrowing<E: Encodable, T: Decodable>(_ i: E, _ type: T.Type) {
    XCTAssertThrowsError(
        try i.decodeTo(T.self)
    )
}


func testDecodingStruct() throws {
    let T = DecodingStruct.self
    try test(EncodingStruct(x: 51), T, val: 51)
    
    try test(EncodingStringStruct(x: "51"), T, val: 51)
    testThrowing(EncodingStringStruct(x: "invalid str"), T)
    
    try test(NilEncodable(x: 51), T, val: 51)
    testThrowing(NilEncodable(), T)
    
    testThrowing(EmptyEncodable(), T)
}

func testDecodingOptionalStruct() throws {
    let T = DecodingOptionalStruct.self
    
    try test(EncodingStruct(x: 51), T, val: 51)
    
    try test(EncodingStringStruct(x: "51"), T, val: 51)
    try test(EncodingStringStruct(x: "invalid str"), T, val: nil)
    
    try test(NilEncodable(x: 51), T, val: 51)
//    try test(NilEncodable(), T, val: nil)
//    
//    try test(EmptyEncodable(), T, val: nil)
}

func testDecodingDefaultStruct() throws {
    let T = DecodingDefaultStruct.self
    
    try test(EncodingStruct(x: 51), T, val: 51)
    
    try test(EncodingStringStruct(x: "51"), T, val: 51)
    try test(EncodingStringStruct(x: "invalid str"), T, val: 777)
    
    try test(NilEncodable(x: 51), T, val: 51)
    try test(NilEncodable(), T, val: 777)
    
    try test(EmptyEncodable(), T, val: 777)
}

func testEncoding() throws {
    let arrGroup : [(any Encodable, any Encodable)] = [
        (EncodingStruct(x: 51), EncodingStruct_(x: 51)),
        (EncodingStringStruct(x: "51"), EncodingStringStruct_(x: "51")),
        (EncodingStringStruct(x: "invalid str"), EncodingStringStruct_(x: "invalid str")),
        (NilEncodable(x: 51), NilEncodable_(x: 51)),
        (NilEncodable(), NilEncodable_())
    ]
    
    for (a, b) in arrGroup {
        XCTAssertEqual(
            String(data: try a.jsonEncoded(), encoding: .utf8),
            String(data: try b.jsonEncoded(), encoding: .utf8)
        )
    }
}
