//
//  Global.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 03.09.25.
//

protocol DataBase: CustomStringConvertible {
	associatedtype Element: Hashable
	associatedtype Elements

	var _elements: Elements { get set }
	var elements: Elements { get }

	var count: Int { get }

	mutating func reset()

}

protocol DataSet: DataBase where Elements == Set<Element> {
	@discardableResult
	mutating func add(_: Element) -> (_: Bool, _: Element)
}

extension DataSet {
	@discardableResult
	mutating func add(_ newElement: Element) -> (_: Bool, _: Element) {
		_elements.insert(newElement)
	}
	var count: Int { _elements.count }
}

protocol DataDict: DataBase where Elements == Dictionary<Element, Set<Element>> {
	@discardableResult
	mutating func add(_: Element, _: Element) -> Result
}

extension DataDict {

	typealias Result = (Bool, Element)

	@discardableResult
	mutating func add(_ a: Element, _ b: Element) -> Result {
		if _elements.keys.contains(a) {
			return _elements[a]?.insert(b) ?? (false, b)
		} else {
			_elements[a] = [b]
			return (true, b)
		}
	}

	var count: Int { _elements.map(\.value.count).max() ?? -1 }
}

protocol Scalar {
	func scale(_: Int) -> Self
	static func * (_: Self, _: Int) -> Self
}

extension DataBase {
	func reset() {
//		for i in _elements {
//			i.value._elements = []
//		}
	}
}

extension Scalar {
	func scale(_ s: Int) -> Self {
		return self * s
	}
}

extension DataBase {
	var count: Int { -1 }
}


