//
//  Triplets.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.08.25.
//

import Foundation

class Primitiv: Triplet {

	private var _i: Int = 1
	var current: Int { _i }

//	static func < (lhs: Primitiv, rhs: Primitiv) -> Bool {
//
//		if lhs.high != rhs.high {
//			return lhs.high < rhs.high
//		} else {
//			return lhs.low < rhs.low
//		}
//
//			//		if lhs.high < rhs.high { return true }
//			//		if lhs.high > rhs.high { return false }
//			//		return lhs.low < rhs.low
//
//	}

	func update(_ i: Int) { _i = i }
}

class Triplets: DataSet {

	typealias Index = Int
	typealias Element = Primitiv
	typealias Elements = Set<Element>

	var _elements: Elements = .init()
	var elements: Elements { _elements }

	var description: String {
		"\(type(of: self))(\(_elements.count))"
	}

	var triplets: Elements {
		_elements
	}

	func high() -> Int {
		_elements.compactMap(\.kat.high.length).max() ?? 1
	}

//	@discardableResult
//	func add(_ newElement: Element) -> (Bool, Element) {
//		_elements.insert(newElement)
//	}

	func reset() {
		_elements = .init()
	}

}
