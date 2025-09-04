//
//  Triplet.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

//class Triplet : Hashable, CustomStringConvertible {
class Triplet: CustomStringConvertible, Hashable {

	let a, b, c: Side
	let scalar: GanzZahl

	var description: String {
		let result: (a: Side, b: Side, c: Side, s: GanzZahl) = (
			a, b, c, scalar
		)
		return "\(result)"
	}

	static func < (lhs: Triplet, rhs: Triplet) -> Bool {
		if lhs.a < rhs.a {
			return true
		}
		if lhs.a > rhs.a {
			return false
		}
		return lhs.b < rhs.b
	}

	static func == (lhs: Triplet, rhs: Triplet) -> Bool {
		lhs.maxKathete == rhs.maxKathete && lhs.minKathete == rhs.minKathete
	}

	static func * (lhs: Triplet, rhs: GanzZahl) -> Triplet {
		.init(lhs.a.length * rhs, lhs.b.length * rhs, lhs.c.length * rhs)!
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(a)
		hasher.combine(b)
	}

	convenience init?(_ num1: Side, _ num2: Side) {
		guard let hyp = (num1.square() + num2.square()).squareRootOnlyInt()
		else {
			return nil
		}
		let num3 = Side(length: GanzZahl(hyp))
		self.init(num1, num2, num3)

	}

	init?(_ num1: Side, _ num2: Side, _ num3: Side) {
		let n = [num1, num2, num3].sorted(by: <)

		(a, b, c) = (n[0], n[1], n[2])
		scalar = gcd(a.length, b.length)

		guard isPythagorean else {
			return nil
		}
	}

	convenience init?(_ num1: GanzZahl, _ num2: GanzZahl) {
		let a = Side(length: num1)
		let b = Side(length: num2)
		self.init(a, b)
	}

	convenience init?(_ num1: GanzZahl, _ num2: GanzZahl, _ num3: GanzZahl) {

		let a = Side(length: num1)
		let b = Side(length: num2)
		let c = Side(length: num3)

		self.init(a, b, c)

	}

	var isPythagorean: Bool {
		a.square() + b.square() == c.square()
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
