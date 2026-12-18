//
//  Euclid.LegPairGenerator.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

extension Euclid {
    /// Generator primitiver pythagoräischer Kathetenpaare nach Euklids Formel.
    struct LegPairGenerator {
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
        /// - Returns: Nächstes primitives Kathetenpaar oder nil.
        /// - Throws: `CancellationError` bei Task-Abbruch.
        mutating func next() throws -> LegPair? {
            while m <= endM {
                if n == 1 { try Task.checkCancellation() }
                let currentM = m
                let currentN = n

                n += 1
                if n >= m {
                    m += 1
                    n = 1
                }

                let parameters = Euclid.Parameters(m: currentM, n: currentN)
                guard parameters.isPrimitiveCondition else {
                    continue
                }

                return parameters.legPair()
            }
            return nil
        }
    }
}
