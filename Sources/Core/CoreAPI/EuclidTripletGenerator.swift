//
//  EuclidTripletGenerator.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  CoreAPI
//

/// Eine Sequenz primitiver pythagoräischer Tripel nach Euklids Formel.
public struct EuclidTripletGenerator: Sequence, IteratorProtocol {
	private var m: Int
	private var n: Int
	private let endM: Int
	private let step: Int

	/// Initialisiert den Generator über einen Bereich.
	/// - Parameters:
	///   - mStart: Erster Wert für `m`.
	///   - mEnd: Letzter eingeschlossener Wert für `m`.
	///   - step: Positive Schrittweite für `m`.
	///   - nStart: Erster Wert für `n`.
	/// - Precondition: `mStart >= 2`, `mEnd >= mStart`, `step > 0` und `1 <= nStart < mStart`.
	public init(mStart: Int, mEnd: Int, step: Int = 1, nStart: Int = 1) {
		precondition(
			mStart >= 2 && mEnd >= mStart && step > 0 && nStart >= 1
				&& nStart < mStart
		)
		self.m = mStart
		self.n = nStart
		self.endM = mEnd
		self.step = step
	}

	/// Liefert das nächste primitive Tripel der Sequenz.
	/// - Returns: Das nächste Tripel oder `nil`, wenn der Parameterbereich erschöpft ist.
	public mutating func next() -> Triplet? {
        next(checkCancellation: {})
    }

    /// Interner Generatorzugriff mit kooperativer Abbruchprüfung.
    /// - Parameter checkCancellation: Prüfung während der Parametersuche.
    /// - Returns: Nächstes primitives Tripel oder nil.
    /// - Throws: Den Fehler der Abbruchprüfung.
    mutating func next(checkCancellation: () throws -> Void) rethrows -> Triplet? {
		while m <= endM {
            if n & 255 == 0 || n == 1 { try checkCancellation() }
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
