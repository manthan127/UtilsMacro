import UtilsMacro

@autoDecodable
struct x: Decodable {
    @decodedFromString(name: "from_ser") let x: Int
    @decodedFromString(defaultValue: 0.55) let y: Double
    @decodedFromString(name: "DefaultAndName", defaultValue: "Default STring") let z: String
    @decodedFromString let p, q: Int
    @decodedFromString let r: Double, s: String
    
    let a,b,c: String
    let d: Double, e: Int, f: Float
}

@autoDecodable
struct x2: Decodable {
    @decodedFromString let a: Int?
    let b: Double?
    
    @decodedFromString let c, d: String?
    @decodedFromString let e: Double?, f: Int?
    
    let g, h: Int?
    let i: Int?, j: Float?
    
    
    @decodedFromString let k: Optional<Int>
    let l: Optional<Double>
    
    @decodedFromString let m, n: Optional<String>
    @decodedFromString let o: Optional<Double>, p: Optional<Int>
    
    let q, r: Int?
    let s: Int?, t: Float?
}

@autoDecodable
struct FailingCases: Decodable {
    let a: Int = 5
    let b: Int = 5
    @decodedFromString let c: Int = 5
    @MainActor @decodedFromString var d: Int
    
    let x: Double = 2, y: String = "", z: Int = 0
    let p: Double = 2, q: String, r: Int = 0
}

//@autoDecodable
//struct x3 {
//    @decodedFromString(name: "stup") let a, b: Int
//    @decodedFromString() let c: Double, d: String
//    @decodedFromString(name: "stup5") var e: Double, f: Int = 5
//}
