
import Foundation

@inline(__always) public func isEven(_ x: Int) -> Bool { (x & 1) == 0 }
@inline(__always) public func isOdd(_ x: Int)  -> Bool { (x & 1) == 1 }

/// true, wenn genau eines ungerade ist (ungerade + gerade)
@inline(__always) public func parityDifferent(_ p: Int, _ q: Int) -> Bool {
    ((p ^ q) & 1) == 1
}

/// Für primitive Tripel gilt: eine Kathete ungerade, die andere gerade, Hypotenuse ungerade.
public func primitiveParityOK(_ t: Triplet) -> Bool {
    return parityDifferent(t.x, t.y) && isOdd(t.z)
}
