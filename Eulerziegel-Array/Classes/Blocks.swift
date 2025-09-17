//
//  Blocks.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//

import Foundation

class Blocks: DataDict {	

	typealias Element = Edge
	typealias Elements = [Element: Set<Element>]
	//typealias Edges = Set<Element>

	typealias Point3D = (a: Element, b: Element, c: Element)

	var _elements: Elements = .init()
	var elements: Elements { _elements }

	var description: String {
		let a = elements.keys.max()?.length ?? -1
		let b = maxValue
		let p = elements.values.map { $0.count(where: { !$0.scalar }) } .reduce(
			0,
			+
		)
		let s = elements.values.map { $0.count(where: { $0.scalar }) }.reduce(
			0,
			+
		)
		let c = elements.count
		let d = elements.values.map({ $0.count }).reduce(0, +)

		let txt =
			"\(type(of: self))(Primitive: %@, Scalare: %@, MaxA: %@, MaxB: %@, CountA: %@, CountB: %@)"

		let result = String(
			format: txt,
			p.frm,
			s.frm,
			a.frm,
			b.frm,
			c.frm,
			d.frm
		)

		return result
	}

	var countScalars: (p: Int, s: Int) {

		let p = elements.values.map { $0.count(where: { !$0.scalar }) }.reduce(
			0,
			+
		)
		let s = elements.values.map { $0.count(where: { $0.scalar }) }.reduce(
			0,
			+
		)

		return (p, s)
	}

	var maxValue: Int {
		elements.values.map({ $0.max()?.length ?? 0 }).max() ?? 0
	}

//	func reset() {
//		_elements = .init()
//	}

	func bricks() -> [Point3D] {

		var result: [Point3D] = []

		for (aEdge, bEdges) in elements where bEdges.count > 1 {

			for bEdge in bEdges {

				let founds = checkC(edge: bEdge, edges: bEdges)

				for cEdge in founds {
					result.append((aEdge, bEdge, cEdge))
				}
			}
		}

		return result
	}

	private func checkC(edge: Element, edges bEdges: Set<Element>) -> Set<Element>
	{
	guard let cEdges = _elements[edge] else {
			return []
		}

		let result = cEdges.intersection(bEdges)

		return result
	}

}
