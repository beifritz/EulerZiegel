//
//  Triplet.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

//class Triplet : Hashable, CustomStringConvertible {
struct Triplet: CustomStringConvertible, Hashable {

	let a, b, c: Side
	let scalar: GanzZahl

	var description: String {
		let result: (a: Side, b: Side, c: Side, s: GanzZahl) = (
			a, b, c, scalar
		)
		return "\(result)"
	}

	static func < (lhs: Self, rhs: Self) -> Bool {
		if lhs.a < rhs.a {
			return true
		}
		if lhs.a > rhs.a {
			return false
		}
		return lhs.b < rhs.b
	}

	static func * (lhs: Self, rhs: Int) -> Self {
		.init(lhs.a.length * rhs, lhs.b.length * rhs, lhs.c.length * rhs)!
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(a)
		hasher.combine(b)
	}

	init?(_ num1: GanzZahl, _ num2: GanzZahl) {
		let num3 = GanzZahl((num1.square() + num2.square()).squareRoot())
		self.init(num1, num2, num3)
	}

	init?(_ num1: GanzZahl, _ num2: GanzZahl, _ num3: GanzZahl) {
		let s = gcd_varadic(num1, num2, num3)
		let n = [num1, num2, num3].sorted(by: <)

		let (a, b, c) = (n[0], n[1], n[2])
		let scalar = s.isScalar

		self.a = .init(length: a, scalar: scalar)
		self.b = .init(length: b, scalar: scalar)
		self.c = .init(length: c, scalar: scalar)
		self.scalar = s

		guard isPythagorean else {
			return nil
		}
	}

	var isPythagorean: Bool {
		return a.square() + b.square() == c.square()
	}

	var isPrimitiv: Bool {
		scalar == 1
	}

	var maxKathete: Side {
		self.b
	}

	var minKathete: Side {
		self.a
	}
}
