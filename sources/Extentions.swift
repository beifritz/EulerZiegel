//
//  Extentions.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

infix operator ± : AdditionPrecedence
infix operator △ : AdditionPrecedence

extension Sequence {
    func count(where predicate: (Element) -> Bool) -> Int {
        reduce(0) { $0 + (predicate($1) ? 1 : 0) }
    }
}

protocol Square {
	var length: Int { get }
	func square() -> UInt128
}

extension Square {
	func square() -> UInt128 {
		let i = UInt128(self.length)
		return i * i
	}
}

extension Edge {

	func square() -> UInt128 {
		let i = UInt128(self.length)
		return i * i
	}

	static func ± (lhs: Edge, rhs: Edge) -> Edge? {
		guard let edge = (lhs.square() + rhs.square()).squareRootOnlyInt()
		else { return nil }
		let gz = Int(clamping: edge)
		return .init(length: gz)
	}

	static func △ (lhs: Edge, rhs: Edge) -> Bool {
		(lhs ± rhs) != nil
	}
}

extension FloatingPoint {

	var isInt: Bool {
		floor(self) == self
	}

}

extension BinaryInteger {

	var frm: String {

		let formatter = NumberFormatter()
		formatter.groupingSeparator = "_"
		formatter.numberStyle = .decimal

		return formatter.string(for: self) ?? "\(self)"
	}

	var isScalar: Bool {
		self != 1
	}

	var toDouble: Double {
		Double(self)
	}

	func squareRoot() -> Self {
		let i = Double(self).squareRoot()
		return .init(i)
	}

	func squareRootOnlyInt() -> Self? {
		let i = Double(self).squareRoot()
		guard i.isInt else {
			return nil
		}
		return .init(i)
	}

	func sqrtQ(_ pass: Double = 0.0000001)-> Double {
		let dbl = Double(self)
		var x1:Double = (dbl * 1.0) / 2
		var x2:Double = (x1 + (dbl / x1)) / 2
		while(abs(x1 - x2) >= pass){
			x1 = x2
			x2 = (x1 + (dbl / x1)) / 2
		}
		return x2
	}

	/// Operator für Int-Hypotenuse (Kompatibilität mit Tests)
	static func ± (lhs: Self, rhs: Self) -> Edge? {
		let a = Edge(length: Int(lhs))
		let b = Edge(length: Int(rhs))
		return a ± b
	}
	
	/// Operator für Int-Dreieck-Check (Kompatibilität mit Tests)
	static func △ (lhs: Self, rhs: Self) -> Bool {
		(lhs ± rhs) != nil
	}
}

// MARK: - GCD Functions

/// Greatest Common Divisor für zwei Werte
func gcd<T: BinaryInteger>(_ a: T, _ b: T) -> T {
	let absA = a.magnitude
	let absB = b.magnitude
	if absB == 0 { return T(absA) }
	return T(gcd(absB, absA % absB))
}

/// Greatest Common Divisor für beliebig viele Werte
func gcd_varadic<T: BinaryInteger>(_ values: T...) -> T {
	values.reduce(0, gcd)
}

// MARK: - Fast Inverse Square Root Functions

/// Standard inverse square root
func InvSqrt(_ x: Float) -> Float {
	guard x > 0 else { return 0 }
	return 1.0 / sqrtf(x)
}

/// Quake's fast inverse square root
func Q_rsqrt(_ x: Float) -> Float {
	guard x > 0 else { return 0 }
	
	let threehalfs: Float = 1.5
	let x2 = x * 0.5
	var y = x
	
	// Evil floating point bit level hacking
	var i = withUnsafeBytes(of: &y) { $0.load(as: UInt32.self) }
	i = 0x5f3759df - (i >> 1)  // Magic number
	y = withUnsafeBytes(of: &i) { $0.load(as: Float.self) }
	
	// Newton iteration (2x for better precision)
	y = y * (threehalfs - (x2 * y * y))
	y = y * (threehalfs - (x2 * y * y))
	
	return y
}

