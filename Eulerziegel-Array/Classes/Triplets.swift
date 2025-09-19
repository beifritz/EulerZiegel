//
//  Triplets.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.08.25.
//

import Foundation

//class Triplet: Triplet {
//
//	private var _i: Int = 1
//	var current: Int { _i }
//
//	func update(_ i: Int) { _i = i }
//}

class Triplets: DataSet {

	class RootTriplet: Triplet {

		private var _i: Int = 1
		var current: Int { _i }

		func update(_ i: Int) { _i = i }
	}

	typealias Index = Int
	typealias Element = RootTriplet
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

	func reset() {
		_elements = .init()
	}

}
