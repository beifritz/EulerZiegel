//
//  Triplets.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.08.25.
//

import Foundation

class Triplets: RandomAccessCollection {

	typealias Index = Int
	typealias Element = Triplet

	private var _triplets: [Element: Int] = [:]

		// Flattened view
	private var flattened: [Element] {
		_triplets.compactMap { $0.key }
	}

	var triplets: [Element: Int] {
		_triplets
	}
		// MARK: - Collection protocol confirmance

	var startIndex: Index { flattened.startIndex }
	var endIndex: Index { flattened.endIndex }

	subscript(index: Index) -> Element {
		flattened[index]
	}

	func index(after i: Index) -> Index { i + 1 }
	func index(before i: Index) -> Index { i - 1 }

	func insert(_ triplet: Triplet) {
		_triplets[triplet] = 1
	}

	func update(_ triplet: Triplet, _ i: Int) {
		_triplets[triplet] = i
	}

}
