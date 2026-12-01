import UtilsMacro

@autoDecodable
struct x {
    @decodedFromString(name: "from_ser") let x: Int
    @decodedFromString(defaultValue: 0.55) let y: Double
    @decodedFromString(name: "DefaultAndName", defaultValue: "Default STring") let z: String
    let a,b,c: String
    let d: Double, e: Int, f: Float
}
