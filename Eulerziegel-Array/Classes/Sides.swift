//
//  Sides.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 16.08.25.
//

struct Sides: CustomStringConvertible {

	private var db: Set<Side> = []

	var description: String {
		"\(db.sorted(by: >))"
	}

	var isNotEmpty: Bool {
		!db.isEmpty
	}

	var sides: Set<Side> {
		db
	}

	init(side: Side) {
		self.db = [side]
	}

	init(sides: Self) {
		self = sides
	}

	init(sides: [Side]) {
		self.db = Set(sides)
	}

	var maxSide: GanzZahl {
		db.max()?.side ?? 0
	}

	@discardableResult
	mutating func add(side: Side) -> Bool {
		db.insert(side).inserted
	}

	mutating func add(sides: Self) {
		db = db.union(sides.sides)
	}

	static func * (lhs: Self, rhs: GanzZahl) -> Self {
		let sides = lhs.db.map({ $0 * rhs })
		return .init(sides: sides)
	}

}
