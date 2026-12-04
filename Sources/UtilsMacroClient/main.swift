import UtilsMacro
import Foundation
import SwiftUI

print(#staticURL("this is a valid url"))
print(#staticHexColor("#AA00FF"))

#if os(iOS)
import UIKit

let image = #staticSystemUIImage("chevron.left")
#endif

do {
    try testDecodingStruct()
    try testDecodingOptionalStruct()
    
    try testDecodingDefaultStruct()
    try testEncoding()
} catch {
    
}

print(fail == 0 ? "✅" : "🙈")
