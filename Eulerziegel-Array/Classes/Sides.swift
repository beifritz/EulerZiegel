//
//  Sides.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 16.08.25.
//

class Sides: CustomStringConvertible, RandomAccessCollection {

	typealias Index = Int
	typealias Element = Side

	private var _db: Set<Element> = []

	var description: String {
		"\(_db.sorted(by: >))"
	}

	var isNotEmpty: Bool {
		!_db.isEmpty
	}

	var sides: Set<Element> {
		_db
	}

	var count: Int {
		self._db.count
	}

	init() {
		self._db = []
	}

	init(side: Element) {
		self._db = [side]
	}

	init(sides: Sides) {
		self._db = sides.sides
	}

	init(sides: [Element]) {
		self._db = Set(sides)
	}

	var maxSide: GanzZahl {
		_db.max()?.length ?? 0
	}

	@discardableResult
	func add(_ newElement: Element) -> Bool {
		_db.insert(newElement).inserted
	}

	func add(_ newElements: Set<Element>) {
		_db = _db.union(newElements)
	}

	// MARK: - Collection protocol confirmance

	// Flattened view
	private var flattened: [Element] {
		_db.compactMap { $0 }
	}

	var startIndex: Index { flattened.startIndex }
	var endIndex: Index { flattened.endIndex }

	subscript(index: Index) -> Element {
		flattened[index]
	}

	func index(after i: Index) -> Index { i + 1 }
	func index(before i: Index) -> Index { i - 1 }

}
