//
//  Triplets.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.08.25.
//

import Foundation

struct Triplets: DataBase, RandomAccessCollection, Equatable {

	typealias Index = Int
	typealias Element = Current
	typealias Elements = Set<Element>

	private var _elements: Elements = .init()
	var elements: Elements { _elements }

	class Current: Triplet {

		private var _i: GanzZahl = 1
		var current: GanzZahl { _i }

		static func == (lhs: Current, rhs: Current) -> Bool {
			lhs.maxKathete == rhs.maxKathete && lhs.minKathete == rhs.minKathete
		}

		func update(_ i: GanzZahl) { _i = i }
	}

	var description: String {
		"\(type(of: self))(\(_elements.count))"
	}

	var triplets: Elements {
		_elements
	}

	func maxA() -> GanzZahl {
		_elements.max(by: {$0.maxKathete < $1.maxKathete})?.maxKathete.length ?? 0
	}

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

	mutating func add(_ newElement: Element) {
		_elements.insert(newElement)
	}

	mutating func reset() {
		_elements = .init()
	}

}
