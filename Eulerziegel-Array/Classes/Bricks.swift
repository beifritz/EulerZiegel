//
//  Bricks.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 08.08.25.
//

import Foundation

class Bricks: DataBase, CustomStringConvertible {

	typealias Element = Brick
	typealias Elements = Set<Element>

	private var _elements: Elements = .init()
	var elements: Elements { _elements }

	var description: String {
		let (p, s) = (
			_elements.count(where: { !$0.scalar.isScalar}),
			_elements.count(where: { $0.scalar.isScalar })
		)

		return "\(type(of: self))(Primitive: \(p), Scalare: \(s)"
	}

	func add(_ brick: Element) {
		_elements.insert(brick)
	}

	func reset() {
		_elements = .init()
	}
}
