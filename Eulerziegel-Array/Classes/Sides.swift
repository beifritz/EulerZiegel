//
//  Sides.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 16.08.25.
//

class Sides: DataBase, RandomAccessCollection, Comparable, Hashable {

	typealias Index = Int
	typealias Element = Side
	typealias Elements = Set<Element>

	private var _elements: Elements = .init()
	var elements: Elements { _elements }

	let aSide: Element

	var description: String {
		"\(aSide) : \(_elements)"
	}

	var isNotEmpty: Bool {
		!_elements.isEmpty
	}

	var sides: Elements {
		_elements
	}

	var count: Int {
		self._elements.count
	}

	init(a: Side, b: Side) {
		self.aSide = a
		self._elements = [b]
	}

//	init(side: Element) {
//		self._db = [side]
//	}

//	init(sides: Sides) {
//		self._db = sides.sides
//	}
//
//	init(sides: [Element]) {
//		self._db = Set(sides)
//	}

	var maxSide: GanzZahl {
		_elements.max()?.length ?? 0
	}

	func count(_ scalar: Bool) -> GanzZahl {
		_elements.count(where: {$0.scalar == scalar})
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(aSide)
	}

	func reset() {
		_elements = .init()
	}

	static func < (lhs: Sides, rhs: Sides) -> Bool {
		lhs.aSide < rhs.aSide
	}

	static func == (lhs: Sides, rhs: Sides) -> Bool {
		lhs.aSide == rhs.aSide
	}

	//@discardableResult
	func add(_ newElement: Element) {
		_elements.insert(newElement)
	}

//	func add(_ newElements: Set<Element>) {
//		bSides = bSides.union(newElements)
//	}

	// MARK: - Collection protocol confirmance

	// Flattened view
	private var flattened: [Element] {
		_elements.compactMap { $0 }
	}

	var startIndex: Index { flattened.startIndex }
	var endIndex: Index { flattened.endIndex }

	subscript(index: Index) -> Element {
		flattened[index]
	}

	func index(after i: Index) -> Index { i + 1 }
	func index(before i: Index) -> Index { i - 1 }

}
