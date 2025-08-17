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
	let scalar: GanzZahl

	init?(_ a: Side, _ b: Side, _ c: Side) {

		if a < b && b < c {
			self.a = a
			self.b = b
			self.c = c
		} else {
			let s = [a, b, c].sorted(by: <)
			self.a = s[0]
			self.b = s[1]
			self.c = s[2]
		}
		self.scalar = gcd_varadic(self.c.side, self.b.side, self.a.side)

		guard isBrick else {
			return nil
		}
	}

	static func < (lhs: Brick, rhs: Brick) -> Bool {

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

		let (aa, bb, cc) = (a.square, b.square, c.square)
		let (ab, ac, bc) = (aa + bb, aa + cc, bb + cc)

		for i in [ab, ac, bc] {
			guard i.sqrt() else {
				return false
			}
		}

		return true
	}

}
