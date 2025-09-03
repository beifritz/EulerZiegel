//
//  Brick.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

//class Brick : CustomDebugStringConvertible, CustomStringConvertible, Hashable, Comparable {
struct Brick: Comparable, Hashable {

	let a, b, c: Side
	let ab, ac, bc: Triplet
	let g: Double

	let volume: Int128
	let scalar: GanzZahl

	var isScalar: Bool {
		scalar.isScalar
	}

	init?(_ a: Side, _ b: Side, _ c: Side) {

		let aa = a.square()
		let bb = b.square()
		let cc = c.square()

		//		if a < b && b < c {
		self.a = a
		self.b = b
		self.c = c
		//		} else {
		//			let s = [a, b, c].sorted(by: <)
		//			self.a = s[0]
		//			self.b = s[1]
		//			self.c = s[2]
		//		}

		self.scalar = gcd_varadic(self.c.length, self.b.length, self.a.length)
		self.volume = a.sideConvert() * b.sideConvert() * c.sideConvert()

		guard let ab = Triplet(a.length, b.length) else { return nil }
		guard let ac = Triplet(a.length, c.length) else { return nil }
		guard let bc = Triplet(b.length, c.length) else { return nil }

		self.ab = ab
		self.ac = ac
		self.bc = bc

		self.g = (aa + bb + cc).squareRoot()

		guard isBrick else {
			return nil
		}
	}

	static func < (lhs: Brick, rhs: Brick) -> Bool {

		//		return lhs.volume < rhs.volume

		if lhs.a < rhs.a {
			return true
		}
		if lhs.a > rhs.a {
			return false
		}

		if lhs.b < rhs.b {
			return true
		}
		if lhs.b > rhs.b {
			return false
		}

		return lhs.c < rhs.c
	}

	private var isBrick: Bool {

		let (aa, bb, cc) = (a.square(), b.square(), c.square())
		let (ab, ac, bc) = (aa + bb, aa + cc, bb + cc)

		for i in [ab, ac, bc] {
			guard i.squareRoot() else {
				return false
			}
		}

		return true
	}

}
