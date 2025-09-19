//
//  Triplet.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

class Triplet: Scalar, CustomStringConvertible, Hashable, Comparable {

	typealias Hypotenuse = Edge

	struct Katheten: Scalar, CustomStringConvertible, Hashable, Equatable, Comparable {

		let a, b: Edge
		let low, high: Edge

		init(_ a: Edge, _ b: Edge) {
			self.a = a
			self.b = b
			(low, high) = a < b ? (a, b) : (b, a)
		}

		var description: String {
			"(\(a), \(b))"
		}

		static func * (_ lhs: Self, _ rhs: Int) -> Self {
			.init(lhs.a * rhs, lhs.b * rhs)
		}

		static func < (lhs: Self, rhs: Self) -> Bool {
			if lhs.high != rhs.high {
				return lhs.high < rhs.high
			} else {
				return lhs.low < rhs.low
			}
		}

		func hash(into hasher: inout Hasher) {
			hasher.combine([high, low])
		}

	}

	let kat: Katheten
	let hyp: Hypotenuse

	private var _scalar: Int!

	var scalar: Int { _scalar }

	var description: String {
		"\(type(of: self))(\(kat), \(hyp)):\(scalar)"
	}

	static func < (lhs: Triplet, rhs: Triplet) -> Bool {
		lhs.kat < rhs.kat
	}

	static func == (lhs: Triplet, rhs: Triplet) -> Bool {
		lhs.kat == rhs.kat
	}

	static func * (lhs: Triplet, rhs: Int) -> Self {
		let k = lhs.kat * rhs
		return	.init(k.a, k.b, lhs.hyp * rhs)!
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(kat)
	}

	required init?(_ k1: Edge, _ k2: Edge, _ hyp: Edge) {
		self.kat = .init(k1, k2)
		self.hyp = hyp
		guard isPythagorean else {
			return nil
		}
		self._scalar = gcd(k1.length, k2.length)
	}

	convenience init?(_ k1: Edge, _ k2: Edge) {
		let hyp: Edge = k1 ± k2
		self.init(k1, k2, hyp)
	}

	convenience init?(_ k1: Int, _ k2: Int, _ hy: Int) {
		let a = Edge(length: k1)
		let b = Edge(length: k2)
		let c = Edge(length: hy)
		self.init(a, b, c)
	}

	var isPythagorean: Bool {
		kat.a.square() + kat.b.square() == hyp.square()
	}

	var isPrimitiv: Bool {
		_scalar == 1
	}
}

