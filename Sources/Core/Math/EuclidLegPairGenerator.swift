//
//  EuclidLegPairGenerator.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  Math
//

/// Eine Sequenz primitiver pythagoräischer Kathetenpaare nach Euklids Formel.
struct EuclidLegPairGenerator: Sequence, IteratorProtocol {
	private var m: Int
	private var n: Int
	private let endM: Int

	/// Initialisiert den Generator über einen Bereich.
	/// - Parameters:
	///   - mStart: Erster Wert für `m`.
	///   - mEnd: Letzter eingeschlossener Wert für `m`.
	/// - Precondition: `mStart >= 2` und `mEnd >= mStart`.
	init(mStart: Int, mEnd: Int) {
		precondition(
			mStart >= 2 && mEnd >= mStart
		)
		self.m = mStart
		self.n = 1
		self.endM = mEnd
	}

	/// Liefert das nächste primitive Kathetenpaar der Sequenz.
	/// - Returns: Das nächste Kathetenpaar oder `nil`, wenn der Parameterbereich erschöpft ist.
	mutating func next() -> LegPair? {
        next(checkCancellation: {})
    }

    /// Interner Generatorzugriff mit kooperativer Abbruchprüfung.
    /// - Parameter checkCancellation: Prüfung während der Parametersuche.
    /// - Returns: Nächstes primitives Kathetenpaar oder nil.
    /// - Throws: Den Fehler der Abbruchprüfung.
    mutating func next(checkCancellation: () throws -> Void) rethrows -> LegPair? {
		while m <= endM {
            if n & 255 == 0 || n == 1 { try checkCancellation() }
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
