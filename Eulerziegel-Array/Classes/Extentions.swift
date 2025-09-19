//
//  Extentions.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

infix operator ± : AdditionPrecedence
infix operator △ : AdditionPrecedence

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

	static func ± (lhs: Edge, rhs: Edge) -> Edge {
		let i = Double(lhs.square() + rhs.square()).squareRoot()
		return .init(length: .init(i))
	}

	static func ± (lhs: Edge, rhs: Edge) -> Edge? {
		guard let edge = (lhs.square() + rhs.square()).squareRootOnlyInt()
		else { return nil }
		let gz = Int(clamping: edge)
		return .init(length: gz)
	}

	static func ± (lhs: Edge, rhs: Edge) -> Bool {
		lhs ± rhs != nil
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

}

