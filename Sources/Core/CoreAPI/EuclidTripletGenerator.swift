//
//  EuclidTripletGenerator.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  CoreAPI
//

/// Generator für pythagoräische Tripel nach Euklid.
public struct EuclidTripletGenerator: Sequence, IteratorProtocol {
	private var m: Int
	private var n: Int
	private let endM: Int
	private let step: Int

	/// Initialisiert den Generator über einen Bereich.
	/// - Parameters:
	///   - mStart: Startwert m (>=2)
	///   - mEnd: Endwert m (>= mStart)
	///   - step: Schrittweite (default 1)
	///   - nStart: Startwert n (default 1)
	public init(mStart: Int, mEnd: Int, step: Int = 1, nStart: Int = 1) {
		precondition(mStart >= 2 && mEnd >= mStart && step > 0 && nStart >= 1)
		self.m = mStart
		self.n = nStart
		self.endM = mEnd
		self.step = step
	}

	public mutating func next() -> Triplet? {
		guard m <= endM else { return nil }
		defer {
			n += 1
			if n >= m { m += step; n = 1 }
		}
		// Primitive-Bedingung grob: ggT==1 und Parität verschieden
		if gcd(m, n) != 1 || ((m ^ n) & 1) == 0 { return next() }
		let m2 = m * m, n2 = n * n
		let u = m2 - n2
		let v = 2 * m * n
		let w = m2 + n2
		return Triplet(a: u, b: v, c: w)
	}
}
