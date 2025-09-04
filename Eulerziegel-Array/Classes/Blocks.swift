//
//  Blocks.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//

import Foundation

class Blocks: DataBase {

	typealias Element = Side
	typealias Elements = [Element: Sides]
	
	typealias Sides = Set<Element>
	typealias Point3D = (a: Element, b: Element, c: Element)

	private var _elements: Elements = .init()
	var elements: Elements { _elements }

	var description: String {
		let a = elements.keys.max()?.length ?? 0
		let b = maxValue
		let p = elements.values.map { $0.count(where: { !$0.scalar }) }.reduce(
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

	//	var noEmptys: Element {
	//		_data
	//	}

	var all: Elements {
		elements
	}

	//	var foundBricks: Bricks {
	//		_bricks
	//	}

	var maxValue: GanzZahl {
		elements.values.map({ $0.max()?.length ?? 0 }).max() ?? 0
	}

	//	func add(_ newElement: Element) {
	//		add(newElement.)
	//	}

	func add(_ side: Side) {
		_elements[side] = .init()
	}

	func add(_ s1: Side, _ s2: Side) {
		let a: Side
		let b: Side

		if s1 > s2 {
			(a, b) = (s1, s2)
		} else {
			(a, b) = (s2, s1)
		}

		if _elements[a] == nil {
			add(a)
		}
		_elements[a]?.insert(b)
	}

	var bricks: [Point3D] {

		var result: [Point3D] = []

		for (aSide, bSides) in elements where bSides.count > 1 {
			for bSide in bSides {

				let founds = checkC(side: bSide, sides: bSides)

				for cSide in founds {
					result.append((aSide, bSide, cSide))
				}
			}
		}

		return result
	}

	private func checkC(side: Side, sides bSides: Sides) -> Sides
	{
		guard let cSides = _elements[side] else {
			return []
		}

		let result = cSides.intersection(bSides)

		return result
	}

	func reset() {
		_elements = .init()
	}

}
