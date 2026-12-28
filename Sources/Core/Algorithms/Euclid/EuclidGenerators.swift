import Foundation

/// Namensraum des Verfahrens Euklid: Suchwege, Tripelquellen und Optionen (`Euclid.DirectSearch`, `Euclid.AllN`, …).
enum Euclid {}

extension Euclid {
    /// Erzeugungsachse von Euklid: Quelle aller primitiven Kathetenpaare.
    ///
    /// Jede Quelle liefert jedes primitive Paar mit Hypotenuse `c ≤ √2 · maxEdge`
    /// genau einmal; das ist eine Obermenge aller Paare mit größerer Kathete
    /// `≤ maxEdge`. Die Aufrufer filtern und skalieren.
    protocol PrimitiveLegPairSource {
        /// Übergibt die primitiven Paare in quellenabhängiger Reihenfolge.
        /// - Parameters:
        ///   - maxEdge: Größte erlaubte Kathete.
        ///   - body: Erhält jedes Paar genau einmal.
        /// - Throws: `CancellationError` bei Task-Abbruch; Fehler aus `body`.
        static func forEachPrimitive(maxEdge: Edge, _ body: (LegPair) throws -> Void) throws
    }
}

extension Euclid {
    /// m/n-Schleife über alle `n < m`, Bedingung `m − n` ungerade und `ggT(m, n) = 1` geprüft (Standard, Option `generator=mn`).
    enum AllN: Euclid.PrimitiveLegPairSource {
        static func forEachPrimitive(maxEdge: Edge, _ body: (LegPair) throws -> Void) throws {
            let maxM = Euclid.Parameters.maximumM(maxEdge: maxEdge)
            guard maxM >= 2 else { return }
            var generator = Euclid.LegPairGenerator(mStart: 2, mEnd: maxM)
            while let pair = try generator.next() { try body(pair) }
        }
    }
}

extension Euclid {
    /// m/n-Schleife mit Schrittweite 2: `n` beginnt mit entgegengesetzter Parität zu `m`,
    /// die Paritätsprüfung entfällt; nur der ggT wird geprüft.
    enum OddStep: Euclid.PrimitiveLegPairSource {
        static func forEachPrimitive(maxEdge: Edge, _ body: (LegPair) throws -> Void) throws {
            let maxM = Euclid.Parameters.maximumM(maxEdge: maxEdge)
            guard maxM >= 2 else { return }
            for m in 2...maxM {
                try Task.checkCancellation()
                var n = m & 1 == 0 ? 1 : 2
                while n < m {
                    if gcd(m, n) == 1 { try body(Euclid.Parameters(m: m, n: n).legPair()) }
                    n += 2
                }
            }
        }
    }
}

extension Euclid {
    /// Berggren-Baum: alle primitiven Tripel aus `(3, 4, 5)` über drei Matrizen, ohne ggT.
    ///
    /// Kinder haben stets eine größere Hypotenuse; Äste mit `c > √2 · maxEdge`
    /// werden daher vollständig abgeschnitten.
    enum BerggrenTree: Euclid.PrimitiveLegPairSource {
        static func forEachPrimitive(maxEdge: Edge, _ body: (LegPair) throws -> Void) throws {
            let maxC = Int(integerSquareRoot(2 * SquareSum(maxEdge) * SquareSum(maxEdge)))
            guard maxC >= 5 else { return }
            var stack: [(a: Int, b: Int, c: Int)] = [(3, 4, 5)]
            var visited = 0
            while let (a, b, c) = stack.popLast() {
                guard c <= maxC else { continue }
                visited += 1
                if visited & 1023 == 0 { try Task.checkCancellation() }
                try body(LegPair(high: a, low: b))
                stack.append((a - 2 * b + 2 * c, 2 * a - b + 2 * c, 2 * a - 2 * b + 3 * c))
                stack.append((a + 2 * b + 2 * c, 2 * a + b + 2 * c, 2 * a + 2 * b + 3 * c))
                stack.append((-a + 2 * b + 2 * c, -2 * a + b + 2 * c, -2 * a + 2 * b + 3 * c))
            }
        }
    }
}

extension Euclid {
    /// Optionsachse von Euklid.
    enum Options {
        static let generator = EulerCore.OptionAxis(key: "generator", values: ["mn", "mn-step", "berggren"], defaultValue: "mn",
                                                     summary: "Primitive Paare: m/n mit Prüfung, m/n in Zweierschritten oder Berggren-Baum")
        static let axes = [generator]
    }
}

extension Euclid {
    /// Arbeit, die je Erzeugungsquelle getrennt spezialisiert wird.
    protocol PrimitiveSourceWork {
        associatedtype Result
        /// Führt die Arbeit mit einer festen Quelle aus.
        /// - Parameter source: Quellentyp.
        /// - Returns: Ergebnis der Arbeit.
        /// - Throws: Fehler der Arbeit, z. B. `CancellationError`.
        func run<S: Euclid.PrimitiveLegPairSource>(_ source: S.Type) throws -> Result
    }
}

extension EulerCore.Configuration {
    /// Wählt die Erzeugungsquelle zu den Optionen; einzige Verzweigung dieser Achse.
    /// - Parameter work: Je Quelle spezialisierte Arbeit.
    /// - Returns: Ergebnis der Arbeit.
    /// - Throws: Fehler der Arbeit.
    func withPrimitiveSource<W: Euclid.PrimitiveSourceWork>(_ work: W) throws -> W.Result {
        switch option(Euclid.Options.generator) {
        case "mn": try work.run(Euclid.AllN.self)
        case "mn-step": try work.run(Euclid.OddStep.self)
        case "berggren": try work.run(Euclid.BerggrenTree.self)
        case let value: preconditionFailure("Geprüfte Konfiguration mit unbekanntem generator=\(value)")
        }
    }
}
