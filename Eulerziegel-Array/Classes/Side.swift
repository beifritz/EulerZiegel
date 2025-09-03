//
//  Side.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//

extension GanzZahl {
	var isScalar: Bool {
		self != 1
	}
}

struct Side: Comparable, CustomStringConvertible, Hashable {
    
	let length: GanzZahl
	let scalar: Bool

	init(length: GanzZahl, scalar: Bool) {

		self.length = length
		self.scalar = scalar

	}

    var description: String {
        "\(length)\(scalar ? "" : "*")"
    }

	func sideConvert<T: BinaryInteger>() -> T {
		return T(length)
	}

	func square() -> UInt128 {
		let big: UInt128 = sideConvert()
		return big * big
	}

	static func * (lhs: Self, rhs: GanzZahl) -> Self {
		.init(length: lhs.length * rhs, scalar: rhs.isScalar )
	}

	static func * (lhs: GanzZahl, rhs: Self) -> Self {
		rhs * lhs
	}

	static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.length < rhs.length
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.length == rhs.length
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(length)
    }

}
