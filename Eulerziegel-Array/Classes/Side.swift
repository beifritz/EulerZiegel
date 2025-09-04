//
//  Side.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//

class Side: Comparable, CustomStringConvertible, Hashable {

	let length: GanzZahl
	let scalar: Bool

	init(length: GanzZahl, scalar: Bool = true) {

		self.length = length
		self.scalar = scalar

	}

    var description: String {
        "\(length)\(scalar ? "" : "*")"
    }

	func sideConvert<T>() -> T where T: BinaryInteger {
		return T(length)
	}

	func square() -> UInt128 {
		self.length.square()
	}

	static func * (lhs: Side, rhs: GanzZahl) -> Side {
		.init(length: lhs.length * rhs, scalar: rhs.isScalar )
	}

	static func * (lhs: GanzZahl, rhs: Side) -> Side {
		rhs * lhs
	}

	static func < (lhs: Side, rhs: Side) -> Bool {
        lhs.length < rhs.length
    }

    static func == (lhs: Side, rhs: Side) -> Bool {
        lhs.length == rhs.length
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(length)
    }

}
