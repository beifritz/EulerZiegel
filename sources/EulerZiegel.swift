//
//  EulerZiegel.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 14.07.25.
//

import Foundation

class EulerZiegel: CustomStringConvertible {

	var description: String {
		"\(_blocks)\n\(_bricks)"
	}

	private var _bricks = Bricks()
	private var _blocks = Blocks()
	private var _triplets = Triplets()
	private let _end: Int

	var blocks: Blocks.Elements {
		_blocks.elements
	}

	var bricks: Bricks.Elements {
		_bricks.elements.filter({ $0.isScalar == false })
	}

	var triplets: Triplets.Elements {
		_triplets.triplets
	}

	init(_ end: Int) {
		_end = end
	}

	private init() { _end = 0 }

	func calcBlocks() {
		calcTriplets()
		calcScalars()
	}

	func calcBricks() {
		let bricks = _blocks.bricks()
		for (a, b, c) in bricks {
			if let brick = Brick(a, b, c) {
				_bricks.add(brick)
			}
		}
	}

	func calcTriplets(
		von: Int = 1,
		bis: Int = Int.max,
		delta: Int = 1,
		onlyPrimitive: Bool = true,
		alg: TripletIterator.Algorithmus = .euclidean
	) {
		let end = min(_end, bis)

		TripletIterator(
			start: von,
			end: end,
			delta: delta,
			alg: alg
		)
		.forEach {
			if let triplet = Triplets.RootTriplet($0, $1, $2),
				!onlyPrimitive || triplet.isPrimitive
			{
				_triplets.add(triplet)
			}
		}

	}

	func calcScalars() {
		let end = _triplets.high()
		for t in _triplets.elements {
			let von = t.current
			let bis = end / t.kat.high.length

			guard von <= bis else {
				continue
			}

			t.update(bis)

			for s in von...bis {
				let st = t.kat.scale(s)
				_blocks.add(st.high, st.low)
			}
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

	func resetBlocks() {
		_blocks.reset()
	}
}

