//
//  Triplet.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

//class Triplet : Hashable, CustomStringConvertible {
class Triplet: CustomStringConvertible, Hashable, Comparable {

	typealias Hypotenuse = Edge

	struct Katheten: Scalar, CustomStringConvertible, Hashable, Equatable, Comparable {

		let a, b: Edge
		let low, high: Edge

		// Inline trivial initializer for performance
		@inline(__always)
		init(_ a: Edge, _ b: Edge) {
			self.a = a
			self.b = b
			(low, high) = a < b ? (a, b) : (b, a)
		}

		// Inline short description property
		@inline(__always)
		var description: String {
			"(\(a), \(b))"
		}

		// Inline simple * operator
		@inline(__always)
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

		// Optimize hash combining by combining array once
		func hash(into hasher: inout Hasher) {
			// Combining both high and low in one combine call to reduce overhead
			hasher.combine([high, low])
		}

	}

	let kat: Katheten
	let hyp: Hypotenuse
	private var _scalar: Int!
	// Inline trivial scalar getter
	@inline(__always)
	var scalar: Int { _scalar }

	// Inline short description property
	@inline(__always)
	var description: String {
		"\(type(of: self))(\(kat), \(hyp)):\(scalar)"
	}

	static func < (lhs: Triplet, rhs: Triplet) -> Bool {
		lhs.kat <  rhs.kat
	}

	static func == (lhs: Triplet, rhs: Triplet) -> Bool {
		lhs.kat == rhs.kat
	}

	static func * (lhs: Triplet, rhs: Int) -> Triplet {
		let k = lhs.kat * rhs
		return	.init(k.a, k.b, lhs.hyp * rhs)!
	}

	// Optimize hash combining by combining array once
	func hash(into hasher: inout Hasher) {
		// Combine both kat and hyp in a single call
		hasher.combine([kat.high, kat.low, hyp])
	}

	init?(_ k1: Edge, _ k2: Edge, _ hyp: Edge) {
		self.kat = .init(k1, k2)
		self.hyp = hyp
		// Cache squares to avoid recomputation
		let aSq = k1.square()
		let bSq = k2.square()
		let hypSq = hyp.square()
		guard aSq + bSq == hypSq
		else { return nil }
		// Calculate scalar once using gcd on both kat lengths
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

	private static func hyp(_ lhs: Edge, _ rhs: Edge) -> Edge {
		// Use integer-based calculation for hyp if possible
		// fallback to Double squareRoot rounded to Int
		let lhsSq = lhs.length * lhs.length
		let rhsSq = rhs.length * rhs.length
		let sum = lhsSq + rhsSq
		let root = Int(Double(sum).rounded().squareRoot())
		return .init(length: root)
	}

	// Inline isPythagorean with cached squares
	@inline(__always)
	var isPythagorean: Bool {
		let aSq = kat.a.square()
		let bSq = kat.b.square()
		let cSq = hyp.square()
		return aSq + bSq == cSq
	}

	// Inline trivial check for primitive
	@inline(__always)
	var isPrimitiv: Bool {
		_scalar == 1
	}
}

