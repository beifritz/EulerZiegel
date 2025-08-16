//
//  Side.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//


struct Side: Comparable, CustomStringConvertible, Hashable {
    
    let side: Block.GanzZahl
	let scalar: Block.GanzZahl

	init(side: Block.GanzZahl, scalar: Block.GanzZahl) {
		self.side = side
		self.scalar = scalar
	}

    var description: String {
        "\(side)\(isScalar ? "" : "*")"
    }

	var isScalar: Bool {
		scalar.isScalar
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
