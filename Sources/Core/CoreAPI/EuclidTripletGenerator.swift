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
			while m <= endM {
				let currentM = m
				let currentN = n

				n += 1
				if n >= m {
					m += step
					n = 1
				}

				let parameters = EuclidParameters(m: currentM, n: currentN)
				guard parameters.isPrimitiveCondition else {
					continue
				}

				return parameters.triplet()
			}
			return nil
		}
}
