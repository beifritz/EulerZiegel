//
//  Blocks.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//

import Foundation

class Blocks: CustomStringConvertible {

	// typealias GanzZahl = Block.GanzZahl
	typealias Point3D = (a: Side, b: Side, c: Side)
	typealias DataType = [Side: Sides]

	private var _data: DataType = [:]
	private var _primitiv = Triplets()
	private var _bricks = Bricks()

	/// ends from array and calc
	/// - Parameter a: is the end of array
	/// - Parameter m: is the end of euklit cals
	private let _end: (a: GanzZahl, m: GanzZahl)

	convenience init(a: GanzZahl) {
		let m: GanzZahl = (a / 2).squareRoot()
		self.init(m: m)
	}

	init(m: GanzZahl) {
		let n = m - 1
		let a = 2 * m * n
		self._end = (a, m)
	}

	var description: String {
		let a = _data.keys.max()?.length ?? 0
		let b = maxValue
		let (p, s) = countScalars
		let c = _data.count
		let d = _data.values.map({ $0.sides.count }).reduce(0, +)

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

//		var p = 0
//		var s = 0
//
//		for (_, bs) in _data {
//			for b in bs {
//				if b.scalar {
//					s += 1
//				} else {
//					p += 1
//				}
//			}
//		}

		func counts(_ b: Bool) -> Int {
			_data.values.map({
				$0.sides.count(where: { $0.scalar == b })
			}).reduce(0, +)
		}

		let p = counts(false)
		let s = counts(true)

		return (p, s)
	}

	var noEmptys: DataType {
		_data
	}

	var all: DataType {
		_data
	}

	var foundBricks: Bricks {
		_bricks
	}

	var maxValue: GanzZahl {
		_data.values.map({ $0.maxSide }).max() ?? 0
	}

	private func _add(_ a: Side, _ b: Side) {
		guard let sides = _data[a] else {
			_data[a] = .init(side: b)
			return
		}

		sides.add(b)
	}

	func addScalars() {
		for (t, von) in _primitiv.triplets {
			let a = t.maxKathete
			let b = t.minKathete
			
			let bis = _end.a / a.length
			guard von <= bis else {
				continue
			}
			for s in von...bis {
				let sa = a * s
				let sb = b * s
				_add(sa, sb)
			}
			_primitiv.update(t, bis)
		}
	}

	func createTriplets() {
		var i = 2
		let delta = 4
		while i <= _end.m {
			let von = i
			i += delta
			let bis = min(i, _end.m)

			TripletIterator(start: von, end: bis).forEach {
				if let triplet = Triplet($0, $1, $2), triplet.isPrimitiv {
					_primitiv.insert(triplet)
				}
			}
		}
	}

	func calc() {

		guard _end.m > 1 else {
			return
		}

		var a: GanzZahl
		var b: GanzZahl

		for m in 2..._end.m {
			let von = (m & 1) + 1
			for n in stride(from: von, through: m, by: 2) {

				guard gcd(m, n) == 1 else {
					continue
				}

				let x = m * m - n * n
				let y = 2 * m * n

				//				if x > y {
				(a, b) = (x, y)
				//				} else {
				//					(a, b) = (y, x)
				//				}

				let aSide = Side(length: a, scalar: false)
				let bSide = Side(length: b, scalar: false)

				_add(aSide, bSide)
			}
		}
	}

	var bricks: [Point3D] {

		var result: [Point3D] = []

		for (aSide, bSides) in _data {

			guard bSides.count > 1 else {
				continue
			}

			for bSide in bSides.sides {

				let founds = checkC(side: bSide, sides: bSides)

				for cSide in founds {
					result.append((aSide, bSide, cSide))
				}
			}
		}

		return result
	}

	func calcBricks() -> [Point3D] {
		var result: [Point3D] = []

		for (aSide, b) in _data {

			var bSides = b.sides

			while bSides.count > 1 {
				let bSide = bSides.removeFirst()
				let bb = bSide.square()
				for cSide in bSides {
					if (bb + cSide.square()).squareRoot() == true {
						result.append((aSide, bSide, cSide))
					}
				}
			}
		}
		
		return result
	}

	func checkC(side: Side, sides: Sides) -> Set<Side> {
		guard let cSides = _data[side]?.sides else {
			return []
		}

		let bSides = sides.sides
		let result = cSides.intersection(bSides)

		return result
	}
}
