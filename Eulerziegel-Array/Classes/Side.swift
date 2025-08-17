//
//  Side.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//

extension GanzZahl {
	var isScalar: Bool {
		self > 1
	}
}

struct Side: Comparable, CustomStringConvertible, Hashable {
    
    let basis, side, scalar: GanzZahl

	init(side: GanzZahl, scalar: GanzZahl) {
		self.side = side
		self.scalar = scalar
		self.basis = side / scalar
	}

	init(_ basis: GanzZahl) {
		self.side = basis
		self.basis = basis
		self.scalar = 1
	}

	init(basis: GanzZahl, scalar: GanzZahl) {
		self.basis = basis
		self.side = basis * scalar
		self.scalar = scalar
	}

    var description: String {
        "\(side)\(isScalar ? "" : "*")"
    }

	var isScalar: Bool {
		scalar.isScalar
	}

	var square: GanzZahl {
		side * side
	}

	static func * (lhs: Self, rhs: GanzZahl) -> Self {
		.init(basis: lhs.basis, scalar: rhs)
	}

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.side < rhs.side
    }
    
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.side == rhs.side
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(side)
    }

}
