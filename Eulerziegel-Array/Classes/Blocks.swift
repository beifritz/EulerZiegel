//
//  Blocks.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//

import Foundation

class Blocks: CustomStringConvertible {

	typealias GanzZahl = Block.GanzZahl
	typealias Point3D = (a: GanzZahl, b: GanzZahl, c: GanzZahl)

	private var _data: [Block] = []

	/// ends from array and calc
	/// - Parameter a: is the end of array
	/// - Parameter m: is the end of euklit cals
	private let _end: (a: GanzZahl, m: GanzZahl)

	/// if true then a side else b side
	private let _maxA: Bool

	init(a: GanzZahl) {
		let m: GanzZahl = (a / 2).sqrt()
		self._end = (a, m)
		self._maxA = false
		initData()
	}

	init(m: GanzZahl) {
		let n = m - 1
		let a = 2 * m * n
		self._end = (a, m)
		self._maxA = true
		initData()
	}

	private func initData() {
		self._data = (0..._end.a).map({ Block(a: $0) })
	}

	var description: String {
		let a = _data.last?.a ?? -1
		let b = maxValue
		let (p, s) = countScalars

		let txt =
			"\(type(of: self))(Primitive: %@, Scalare: %@, MaxA: %@, MaxB: %@)"
		let result = String(format: txt, p.frm, s.frm, a.frm, b.frm)

		return result
	}

	var countScalars: (p: Int, s: Int) {
		let p = _data.map({ $0.countScalarsNO }).reduce(0, +)
		let s = _data.map({ $0.countScalarsYES }).reduce(0, +)

		return (p, s)
	}

	var noEmptys: [Block] {
		_data.filter(\.noEmpty)
	}

	var all: [Block] {
		_data
	}

	var maxValue: GanzZahl {
		noEmptys.map(\.maxValue).max() ?? 0
	}

	private func _add(_ x: GanzZahl, _ y: GanzZahl, scalar: GanzZahl) -> Int? {

		let a, b: GanzZahl
		if x < y {
			(a, b) = (x, y)
		} else {
			(a, b) = (y, x)
		}

		let endA = _maxA ? a : b
		if endA <= _end.a && a > 0 {
			let i = Int(a)
			let side = Side(side: b, scalar: scalar)
			_data[i].bSides.insert(side)
			return i
		}

		return nil
	}

	private func _add(_ x: GanzZahl, _ y: GanzZahl) -> Int? {

		let (a, b) = x < y ? (x, y) : (y, x)

		let endA = _maxA ? a : b
		if endA <= _end.a && a > 0 {
			let i = Int(a)
			let g = gcd(b, a)
			let side = Side(side: b, scalar: g)
			_data[i].bSides.insert(side)
			return i
		}

		return nil
	}

	private func _get(_ a: GanzZahl) -> Block? {

		guard _data.indices.contains(a) else {
			return nil
		}

		return _data[a]
	}

	func addScalars() {

		for blk in _data {
			guard blk.bSides.isEmpty == false else {
				continue
			}

			for (a, b, s) in blk.scalars {
				_ = _add(a, b, scalar: s)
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

				let a = m * m - n * n
				let b = 2 * m * n

				if let i = _add(a, b, scalar: 1) {
					_data[i].setMaxScalar(_end.a / i)
				}
			}
		}
	}

	var bricks: [Point3D] {

		var result: [Point3D] = []

		for block in _data {

			guard block.bSides.count > 1 else {
				continue
			}

			let a = block.a
			let bSides = block.bSides

			for bSide in bSides {
				let b = bSide.side
				guard let blk = _get(b) else {
					continue
				}


				let cSides = blk.bSides
				let founds = cSides.intersection(bSides)

				for c in founds.map(\.side) {
					result.append((a, b, c))
				}
			}
		}

		return result
	}

}
