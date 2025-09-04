//
//  Brick.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

//class Brick : CustomDebugStringConvertible, CustomStringConvertible, Hashable, Comparable {
struct Brick: Comparable, Hashable {

	let side: (a: Side, b: Side, c: Side)
	let triplets: (ab: Triplet, ac: Triplet, bc: Triplet)
	let g: KommaZahl

	let volume: UInt128
	let scalar: GanzZahl

	var isScalar: Bool {
		scalar.isScalar
	}

	init?(_ a: Side, _ b: Side, _ c: Side) {

		self.side = (a, b, c)

		self.scalar = gcd_varadic(
			self.side.c.length,
			self.side.b.length,
			self.side.a.length
		)
		self.volume = a.sideConvert() * b.sideConvert() * c.sideConvert()

		guard let ab = Triplet(a, b),
			let ac = Triplet(a, c),
			let bc = Triplet(b, c)
		else { return nil }

		self.triplets = (ab, ac, bc)

		self.g = KommaZahl(a.square() + b.square() + c.square()).squareRoot()

		guard isBrick else {
			return nil
		}
	}

	static func < (lhs: Brick, rhs: Brick) -> Bool {
		lhs.side < rhs.side
	}

	static func == (lhs: Brick, rhs: Brick) -> Bool {
		lhs.side == rhs.side
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(side.a)
		hasher.combine(side.b)
		hasher.combine(side.c)
	}

	private var isBrick: Bool {
		func fn(_ i: Side) -> UInt128 { i.square() }

		let (aa, bb, cc) = (fn(side.a), fn(side.b), fn(side.c))
		let (ab, ac, bc) = (aa + bb, aa + cc, bb + cc)

		for i in [ab, ac, bc] {
			guard i.squareRoot() else {
				return false
			}
		}

		return true
	}

}
