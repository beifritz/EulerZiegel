//
//  Brick.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

//class Brick : CustomDebugStringConvertible, CustomStringConvertible, Hashable, Comparable {
struct Brick: Comparable, Hashable {

	let edge: (a: Edge, b: Edge, c: Edge)
	let triplets: (ab: Triplet, bc: Triplet, ca: Triplet)
	let g: Double

	let volume: UInt128
	let scalar: Int

	var isScalar: Bool {
		scalar.isScalar
	}

	init?(_ a: Edge, _ b: Edge, _ c: Edge) {

		self.edge = (a, b, c)

		self.scalar = gcd_varadic(
			self.edge.c.length,
			self.edge.b.length,
			self.edge.a.length
		)
		self.volume = a.edgeConvert() * b.edgeConvert() * c.edgeConvert()

		guard let ab = Triplet(a, b),
			  let bc = Triplet(b, c),
			  let ca = Triplet(c, a)
		else { return nil }

		self.triplets = (ab, bc, ca)

		self.g = Double(a.square() + b.square() + c.square()).squareRoot()

		guard isBrick else {
			return nil
		}
	}

	static func < (lhs: Brick, rhs: Brick) -> Bool {
		lhs.edge < rhs.edge
	}

	static func == (lhs: Brick, rhs: Brick) -> Bool {
		lhs.volume == rhs.volume
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(volume)
	}

	private var isBrick2: Bool {

		func fn(_ i: Edge) -> UInt128 { i.square() }

		let (aa, bb, cc) = (fn(edge.a), fn(edge.b), fn(edge.c))
		let (ab, ac, bc) = (aa + bb, aa + cc, bb + cc)

		for i in [ab, ac, bc] {
			guard i.squareRootOnlyInt() != nil else {
				return false
			}
		}

		return true
	}

	private var isBrick: Bool {

		let (a, b, c) = (edge.a, edge.b, edge.c)

		guard a ± b, b ± c, c ± a
		else { return false }

		return true
	}

}
