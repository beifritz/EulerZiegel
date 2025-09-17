//
//  Bricks.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 08.08.25.
//

import Foundation

class Bricks: DataBase {

	typealias Element = Brick
	typealias Elements = Set<Element>

	var _elements: Elements = .init()
	var elements: Elements { _elements }

	var description: String {
		let (p, s) = (
			_elements.count(where: { !$0.scalar.isScalar}),
			_elements.count(where: { $0.scalar.isScalar })
		)

		return "\(type(of: self))(Primitive: \(p), Scalare: \(s)"
	}

	@discardableResult
	func add(_ brick: Element) -> (Bool, Element) {
		_elements.insert(brick)
	}

	func reset() {
		_elements = .init()
	}
}
