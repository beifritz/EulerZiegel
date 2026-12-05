//
//  EuclidLegPairGenerator.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  Math
//

/// Generator primitiver pythagoräischer Kathetenpaare nach Euklids Formel.
struct EuclidLegPairGenerator {
	private var m: Int
	private var n: Int
	private let endM: Int

	/// Initialisiert den Generator über einen Bereich.
	/// - Parameters:
	///   - mStart: Erster Wert für `m`.
	///   - mEnd: Letzter eingeschlossener Wert für `m`.
	/// - Precondition: `mStart >= 2` und `mEnd >= mStart`.
	init(mStart: Int, mEnd: Int) {
		assert(
			mStart >= 2 && mEnd >= mStart
		)
		self.m = mStart
		self.n = 1
		self.endM = mEnd
	}

    /// Interner Generatorzugriff mit kooperativer Abbruchprüfung.
    /// - Parameter checkCancellation: Prüfung während der Parametersuche.
    /// - Returns: Nächstes primitives Kathetenpaar oder nil.
    /// - Throws: Den Fehler der Abbruchprüfung.
    mutating func next(checkCancellation: () throws -> Void) rethrows -> LegPair? {
		while m <= endM {
            if n == 1 { try checkCancellation() }
			let currentM = m
			let currentN = n

			n += 1
			if n >= m {
				m += 1
				n = 1
			}

			let parameters = EuclidParameters(m: currentM, n: currentN)
			guard parameters.isPrimitiveCondition else {
				continue
			}

			return parameters.legPair()
		}
		return nil
	}
}
