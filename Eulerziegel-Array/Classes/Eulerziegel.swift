//
//  Eulerziegel.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 14.07.25.
//

import Foundation

class Eulerziegel: CustomStringConvertible {

	var description: String {
		"\(_blocks)\n\(_bricks)"
	}

	private var _bricks = Bricks()
	private var _blocks = Blocks()
	private var _triplets = Triplets()
	private let _end: (m: GanzZahl, a: GanzZahl)

	var blocks: Blocks.Elements {
		_blocks.elements
	}

	var bricks: Bricks.Elements {
		_bricks.elements.filter({ $0.isScalar == false })
	}

	var triplets: Triplets.Elements {
		_triplets.triplets
	}

	convenience init(a: GanzZahl) {
		let m: GanzZahl = (a / 2).squareRoot()
		self.init(m: m)
	}

	init(m: GanzZahl) {
		let a = 2 * m * (m - 1)
		_end = (m, a)
	}

	func calcBlocks() {
		calcTriplets()
		calcScalars()
	}

	func calcBricks() {
		for (a, b, c) in _blocks.bricks {
			if let brick = Brick(a, b, c) {
				_bricks.add(brick)
			}
		}
	}

	func calcTriplets(
		von: GanzZahl = 2,
		bis: GanzZahl = GanzZahl.max,
		delta: GanzZahl = 1,
		onlyPrimitiv: Bool = true
	) {
		let end = min(_end.m, bis)

		TripletIterator(
			start: von,
			end: end,
			delta: delta,
			onlyPrimitiv: onlyPrimitiv
		)
		.forEach {
			if let triplet = Triplets.Current($0, $1, $2) {
				_triplets.add(triplet)
			}
		}

	}

	func calcScalars() {
		let end = _triplets.maxA()
		for t in _triplets.elements {
			let von = t.current
			let bis = end / t.maxKathete.length
			guard von <= bis else {
				continue
			}
			for s in von...bis {
				let sa = t.a * s
				let sb = t.b * s
				_blocks.add(sa, sb)
			}
			t.update(bis)
		}
	}

	func resetTriplets() {
		_triplets.reset()
	}

	func resetScalars() {
		_blocks.reset()
	}

	func resetBricks() {
		_bricks.reset()
	}
}
