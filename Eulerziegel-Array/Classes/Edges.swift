//
//  Edges.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 16.08.25.
//

class Edges: DataBase, Comparable, Hashable {

	typealias Element = Edge
	typealias Elements = Set<Element>

	var _elements: Elements = .init()
	var elements: Elements { _elements }

	let aEdge: Element

	var description: String {
		"\(aEdge) : \(_elements)"
	}

	var bEdges: Elements {
		_elements
	}

	var count: Int {
		self._elements.count
	}

	init(a: Edge, b: Edge) {
		self.aEdge = a
		self._elements = [b]
	}

	var maxEdge: Int {
		_elements.max()?.length ?? 0
	}

	func count(_ scalar: Bool) -> Int {
		_elements.count(where: {$0.scalar == scalar})
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(aEdge)
	}

	static func < (lhs: Edges, rhs: Edges) -> Bool {
		lhs.aEdge < rhs.aEdge
	}

	static func == (lhs: Edges, rhs: Edges) -> Bool {
		lhs.aEdge == rhs.aEdge
	}

	@discardableResult
	func add(_ newElement: Element)  -> (Bool, Element) {
		_elements.insert(newElement)
	}

}
