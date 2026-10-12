//
//  Edge.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 07.08.25.
//

/// class: wegen dem Zeiger
struct Edge: Comparable, CustomStringConvertible, Hashable {

	let length: Int
	let scalar: Bool

	init(length: Int, scalar: Bool = true) {
		self.length = length
		self.scalar = scalar
	}

    var description: String {
		"\(scalar ? "" : "+")\(length)"
    }

	func edgeConvert<T>() -> T where T: BinaryInteger {
		return T(length)
	}

	static func * (lhs: Edge, rhs: Int) -> Edge {
		.init(length: lhs.length * rhs, scalar: rhs.isScalar )
	}

	static func * (lhs: Int, rhs: Edge) -> Edge {
		rhs * lhs
	}

	static func < (lhs: Edge, rhs: Edge) -> Bool {
        lhs.length < rhs.length
    }

    static func == (lhs: Edge, rhs: Edge) -> Bool {
        lhs.length == rhs.length
    }

	func hash(into hasher: inout Hasher) {
        hasher.combine(length)
		//hasher.combine(scalar)
    }

}
