//
//  Blocks.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//

import Foundation

class Blocks: CustomStringConvertible {

	typealias GanzZahl = Block.GanzZahl
	typealias Point3D = (a: Side, b: Side, c: Side)
	typealias DataType = [Side: Sides]

	private var _data: DataType = [:]

	/// ends from array and calc
	/// - Parameter a: is the end of array
	/// - Parameter m: is the end of euklit cals
	private let _end: (a: GanzZahl, m: GanzZahl)

	init(a: GanzZahl) {
		let m: GanzZahl = (a / 2).sqrt()
		self._end = (a, m)
	}

	init(m: GanzZahl) {
		let n = m - 1
		let a = 2 * m * n
		self._end = (a, m)
	}

	var description: String {
		let a = _data.keys.map { $0.side }.max() ?? 0
		let b = maxValue
		let (p, s) = countScalars

		let txt =
			"\(type(of: self))(Primitive: %@, Scalare: %@, MaxA: %@, MaxB: %@)"
		let result = String(format: txt, p.frm, s.frm, a.frm, b.frm)

		return result
	}

	var countScalars: (p: Int, s: Int) {
		let p = _data.values.map({$0.sides.count(where: {$0.isScalar == false})}).reduce(0, +)
		let s = _data.values.map({$0.sides.count(where: {$0.isScalar == true })}).reduce(0, +)

		return (p, s)
	}

	var noEmptys: DataType {
		_data
	}

	var all: DataType {
		_data
	}

	var maxValue: GanzZahl {
		_data.values.map({ $0.maxSide }).max() ?? 0
	}

	private func _add(_ a: Side, _ b: Side) {

		if _data[a] == nil {
			_data[a] = .init(side: b)
		} else {
			_data[a]?.add(side: b)
		}
	}

	private func _add(_ a: Side, _ b: Sides) {

		if _data[a] == nil {
			_data[a] = .init(sides: b)
		} else {
			_data[a]?.add(sides: b)
		}
	}

	func addScalars() {

		for (aSide, bSides) in _data {

			guard bSides.isNotEmpty else {
				continue
			}

			let end = _end.a / aSide.side

			guard end > 1 else {
				continue
			}

			for s in 2...end {
				let sa = aSide * s
				let sb = bSides * s
				_add(sa, sb)
			}
		}

	}

	func calc() {

		guard _end.m > 1 else {
			return
		}

		for m in 2..._end.m {
			let von = (m & 1) + 1
			for n in stride(from: von, through: m, by: 2) {

				guard gcd(m, n) == 1 else {
					continue
				}

				let x = m * m - n * n
				let y = 2 * m * n
				let a, b: GanzZahl
				
				if x > y {
					(a, b) = (x, y)
				} else {
					(a, b) = (y, x)
				}

				let aSide = Side(a)
				let bSide = Side(b)

				_add(aSide, bSide)
			}
		}
	}

	var bricks: [Point3D] {

		var result: [Point3D] = []

		for (aSide, b) in _data {

			let bSides = b.sides
			guard bSides.count > 1 else {
				continue
			}

			for bSide in bSides {

				guard let cSides = _data[bSide]?.sides else {
					continue
				}

				let founds = cSides.intersection(bSides)

				for cSide in founds {
					result.append((aSide, bSide, cSide))
				}
			}
		}

		return result
	}

}
