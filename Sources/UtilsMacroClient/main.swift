import UtilsMacro
//import Foundation
//import SwiftUI

//print(#staticURL("not a url"))
//#staticHexColor("#AA00FF")

//#if os(iOS)
//import UIKit

//let image = #staticSystemUIImage("chevron.left")
//#endif

do {
    try testDecodingStruct()
    try testDecodingOptionalStruct()
    
    try testDecodingDefaultStruct()
    try testEncoding()
} catch {
    
}

print(fail == 0 ? "✅" : "🙈")

@inlinable public func zipTuple<Sequence1: Sequence, Sequence2: Sequence>(
    _ sequence1: Sequence1, _ sequence2: Sequence2
) -> [(Sequence1.Element, Sequence2.Element)] {
    zip(sequence1, sequence2).map {
        ($0, $1)
    }
}
