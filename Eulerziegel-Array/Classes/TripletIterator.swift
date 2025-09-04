//
//  TripletIterator.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 30.08.25.
//

struct TripletIterator<T>: Sequence, IteratorProtocol where T: BinaryInteger {

	private var current: Position!
	private let end, delta: Position
	private let onlyPrimitiv: Bool

	private struct Position: Comparable {
		let m, n: T

		static func <(lhs: Self, rhs: Self) -> Bool {
			guard lhs.m == rhs.m else {
				return lhs.m < rhs.m
			}
			return lhs.n < rhs.n
		}

		func inc(_ delta: Self, _ fn: (T) -> T) -> Self {
			let n = self.n + delta.n
			if n < self.m {
				return .init(m: self.m, n: n)
			}
			let m = self.m + delta.m
			return .init(m: m, n: fn(m))
		}
	}

	init(
		start startM: T = 2,
		end: T,
		delta deltaM: T = 1,
		onlyPrimitiv: Bool = true
	) {

		assert(startM > 1)
		assert(startM <= end)
		assert(deltaM > 0)

		self.onlyPrimitiv = onlyPrimitiv
		self.end = Position(m: end, n: end - 1)

		let deltaN: T = onlyPrimitiv ? 2 : 1
		self.delta = Position(m: deltaM, n: deltaN)

		let startN = startN(startM)
		self.current = Position(m: startM, n: startN)
	}

	private func startN(_ m: T) -> T {
		guard onlyPrimitiv else {
			return 1
		}
		return (m & 1) == 0 ? 1 : 2
	}

	mutating func next() -> (u: T, v: T, w: T)? {

		defer {
			current = current.inc(delta, startN)
		}

		guard current <= end else {
			return nil
		}

		let m = current.m
		let n = current.n
		let mm = m * m
		let nn = n * n

		let u = mm - nn
		let v = 2 * m * n
		let w = mm + nn

		return (u, v, w)
	}

}
