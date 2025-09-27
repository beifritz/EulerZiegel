//
//  Triplet.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation
import Playgrounds
import SwiftUI

class Triplet: Scalar, CustomStringConvertible, Hashable, Comparable {

	typealias Hypotenuse = Edge

	struct Katheten: Scalar, CustomStringConvertible, Hashable, Equatable,
		Comparable
	{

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
	
	/// Kompatibilitäts-Property für Tests
	var hypotenuse: Hypotenuse { hyp }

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
		return .init(k.a, k.b, lhs.hyp * rhs)!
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
		guard let hyp = (k1 ± k2) else { return nil }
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

	var isPrimitive: Bool {
		_scalar == 1
	}
}

#Playground {
	guard
		let triplet1 = Triplet(3, 4, 5),
		let triplet2 = Triplet(Edge(length: 5), Edge(length: 12)),
		let triplet3 = Triplet(
			Edge(length: 8),
			Edge(length: 15),
			Edge(length: 17)
		)
	else { return }

	_ = triplet1 * 2

	_ = triplet1.isPrimitive

	_ = triplet2.isPythagorean

	let triplets: Set<Triplet> = [triplet1, triplet2, triplet3]
	_ = triplets.sorted()

}


#Preview {
    VStack {

        if let triplet1 = Triplet(3, 4, 5) {
			Text(triplet1.description)
        }
        if let triplet2 = Triplet(5, 12, 13) {
            Text(triplet2.description)
        }
        if let triplet3 = Triplet(8, 15, 17) {
            Text(triplet3.description)
        }
        if let triplet4 = Triplet(7, 24, 25) {
            Text(triplet4.description)
        }
        if let triplet5 = Triplet(20, 21, 29) {
            Text(triplet5.description)
        }
    }
    .frame(minWidth: 400, minHeight: 300)
    .padding()
}

