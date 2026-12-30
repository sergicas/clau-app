import CoreGraphics
import Foundation
let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
for w in list where (w[kCGWindowOwnerName as String] as? String ?? "").contains("Clau") {
    print(w[kCGWindowNumber as String]!, w[kCGWindowOwnerName as String]!, w[kCGWindowBounds as String]!, w[kCGWindowLayer as String]!)
}
