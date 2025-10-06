// EZMath.swift (fix)
// - gcd(): Binary GCD (Stein) — ohne &-
// - isPerfectSquare(): Mod-Filter + Double/NR
// - parity-Helpers

import Foundation

// MARK: - GCD (Binary GCD / Stein)

@inlinable
@inline(__always)
public func gcd<T: BinaryInteger>(_ a0: T, _ b0: T) -> T where T.Magnitude: FixedWidthInteger {
    typealias U = T.Magnitude
    var a: U = a0.magnitude
    var b: U = b0.magnitude
    if a == 0 { return T(b) }
    if b == 0 { return T(a) }

    let shift = (a | b).trailingZeroBitCount
    a >>= a.trailingZeroBitCount

    repeat {
        b >>= b.trailingZeroBitCount
        if a > b { swap(&a, &b) }
        b = b - a               // <— normaler Subtraktor, kein &-
    } while b != 0

    return T(a << shift)
}

// MARK: - Perfect Square

@inlinable
@inline(__always)
public func isPerfectSquare<T: FixedWidthInteger & UnsignedInteger>(_ n: T) -> Bool {
    if n == 0 { return true }
    let r16 = n & 0xF
    if !(r16 == 0 || r16 == 1 || r16 == 4 || r16 == 9) { return false }

    if T.bitWidth <= 53 || n < (T(1) << 53) {
        let root = T(Double(n).squareRoot().rounded(.down))
        return root &* root == n || (root &+ 1) &* (root &+ 1) == n
    }

    let bits = T.bitWidth - n.leadingZeroBitCount
    var x = T(1) << ((bits + 1) >> 1)
    while true {
        let q = n / x
        let y = (x &+ q) >> 1
        if y >= x { break }
        x = y
    }
    return x &* x == n
}

@inlinable
@inline(__always)
public func isPerfectSquare<T: FixedWidthInteger & SignedInteger>(_ n: T) -> Bool {
    if n < 0 { return false }
    return isPerfectSquare(n.magnitude)
}

// MARK: - Kleine Helfer

extension BinaryInteger {
    @inlinable @inline(__always)
    public var isEven: Bool { (self & 1) == 0 }

    @inlinable @inline(__always)
    public func parityEquals(_ other: Self) -> Bool { ((self ^ other) & 1) == 0 }
}
