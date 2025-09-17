//
//  TripletIterator.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 30.08.25.
//
import Foundation

fileprivate extension Bool {
	func toInt<T>() -> T where T: BinaryInteger {
		T(self ? 1 : 0)
	}
}

fileprivate extension BinaryInteger {
	var isOdd : Bool { (self & 1) == 1 }
}

struct TripletIterator<T>: Sequence, IteratorProtocol where T: BinaryInteger {

	private var current: Position!
	private let end: Position
	private let delta: T

	private struct Position: Comparable {

		var m, n, fln: T

		static func < (lhs: Self, rhs: Self) -> Bool {
			lhs.fln < rhs.fln
		}

		static func == (lhs: Self, rhs: Self) -> Bool {
			lhs.fln == rhs.fln
		}

		init(m: T, n: T) {

			assert(m > 1)
			assert(n < m)

			self.m = m
			self.n = n
			self.fln = Self.fln(m, n)
		}

		init(_ f: T) {
			let (m, n) = Self.fln(f)
			self.init(m: m, n: n)
		}

		mutating func inc(_ delta: T) {
			n += 1
			if m <= n {
				m += delta
				n = 1
			}
			fln = Self.fln(m, n)
		}

		private static func fln(_ m: T, _ n: T) -> T {
			(m - 2) * (m - 1) / 2 + n
		}

		private static func fln(_ i: T) -> (m: T, n: T) {

			let dbl = Double(i)

			let mDouble = ((8 * dbl - 7).squareRoot() + 3) / 2
			let mRounded = mDouble.rounded(.down)

			let nDouble = mRounded * (mDouble - mRounded) + 1
			let nRounded = nDouble.rounded(.down)

			let m = T(mRounded)
			let n = T(nRounded)

			return (m, n)
		}

	}

	init(
		start s: T = 1,
		end e: T,
		delta: T = 1,
	) {

		// die 4 habe ich durch Number Tests gefunden
		let start = Swift.max(s / 4, 1)
		let end = Swift.max(e / 4, 1)

		assert(start > 0)
		assert(start <= end)
		assert(delta > 0)

		self.end = .init(end)
		self.current = .init(start)
		self.delta = delta
	}

	mutating func next() -> (u: T, v: T, w: T)? {

		defer {
			current.inc(delta)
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
