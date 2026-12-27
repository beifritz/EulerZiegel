//
//  BruteForce.DirectSearch.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 13.10.26.
//

extension BruteForce {
    /// Eine absichtlich direkte Referenzsuche über alle drei Kanten.
    ///
    /// Die Schleifen erzeugen ausschließlich kanonische Kombinationen
    /// `a > b > c`. Dadurch entstehen keine Duplikate.
    enum DirectSearch: CountsFilterSteps, ReferenceSearchPath, ClassifiesCombinations {
        static let filterGroups: [EulerCore.FilterGroup] = [
            .bruteForce, .init(title: "Primitiv", counters: [.init("ggT > 1 verworfen", \.nonPrimitiveHits)])
        ]
        static let algorithm = EulerCore.Algorithm.bruteForce
        static let mode = EulerCore.Mode.direct
        static let summary = "Direkte Kantenkombinationen"
        static var optionAxes: [EulerCore.OptionAxis] { BruteForce.Options.axes }
        /// Referenz nur ohne Vorfilter: Unterkante, Parität und Quadratreste aus.
        static var referenceOptions: EulerCore.Options {
            EulerCore.Options(Dictionary(uniqueKeysWithValues: BruteForce.Options.axes.map { ($0.key, "off") }))
        }

        /// Prüft Kantenkombinationen direkt und ruft die Abbruchprüfung auf.
        /// - Parameters:
        ///   - lowerBound: Kleinste positive Kante.
        ///   - upperBound: Größte Kante.
        ///   - options: Fehlende Achsen gelten als `off`.
        ///   - largestEdges: Teilbereich für a; b und c behalten die globalen Grenzen.
        ///   - hooks: Add-ons des Bereichs. Nur `AddOns.FilterCountingHooks` liefert die Filterstatistik.
        /// - Returns: Kanonisch sortierte Ziegel.
        /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
        static func scan<H: SearchHooks>(
            from lowerBound: Edge,
            to upperBound: Edge,
            options: EulerCore.Options = [:],
            largestEdges: ClosedRange<Edge>,
            hooks: H
        ) throws -> [Brick] {
            // Filtertyp einmal je Bereich wählen; die Schleifen werden je Typ spezialisiert.
            try BruteForce.Options.withFilter(options, Scan(lowerBound: lowerBound, upperBound: upperBound, largestEdges: largestEdges, hooks: hooks))
        }

        /// Direktsuche eines Bereichs, je Filtertyp spezialisiert.
        private struct Scan<H: SearchHooks>: BruteForce.FilterWork {
            let lowerBound: Edge
            let upperBound: Edge
            let largestEdges: ClosedRange<Edge>
            let hooks: H

            func run<F: BruteForce.Filter>(_ filter: F.Type) throws -> [Brick] {
                try scan(from: lowerBound, to: upperBound, largestEdges: largestEdges, hooks: hooks, filter: filter)
            }
        }

        /// Prüft Kantenkombinationen mit dem Filter als Typ `F`.
        private static func scan<H: SearchHooks, F: BruteForce.Filter>(
            from lowerBound: Edge,
            to upperBound: Edge,
            largestEdges: ClosedRange<Edge>,
            hooks: H,
            filter: F.Type
        ) throws -> [Brick] {
            // Grenzen prüft EulerCore.Configuration; ein Ziegel braucht drei verschiedene Kanten.
            precondition(lowerBound >= 1)
            assert(upperBound <= EulerCore.maximumEdge)
            guard upperBound - lowerBound >= 2 else { return [] }

            var bricks: [Brick] = []

            let first = max(lowerBound + 2, largestEdges.lowerBound)
            let last = min(upperBound, largestEdges.upperBound)
            guard first <= last else { return [] }
            for a in first...last {
                try hooks.step(a - first, of: last - first + 1)
                let start = F.Bound.start(of: a, minimum: lowerBound)
                countLowerBoundSkips(start - lowerBound, combinations: combinations(below: start, minimum: lowerBound), hooks: hooks)
                let bRange = start..<a
                let bStep = F.Parity.skipsOddPairs && a.isOdd ? 2 : 1
                let bStart =
                    bStep == 2
                    ? firstEven(in: bRange)
                    : bRange.lowerBound

                guard let bStart else { continue }

                // Kurze Partnerschleifen ohne Prüfungen innerhalb der Kante (`WithoutInnerChecks`).
                if a - bStart > WithoutInnerChecks<H>.span {
                    try scanPartners(of: a, from: bStart, by: bStep, start: start, lowerBound: lowerBound,
                                     hooks: hooks, filter: F.self, into: &bricks)
                } else {
                    try scanPartners(of: a, from: bStart, by: bStep, start: start, lowerBound: lowerBound,
                                     hooks: WithoutInnerChecks(base: hooks), filter: F.self, into: &bricks)
                }
            }

            // Bei ungeradem a überspringt die Schrittweite alle ungeraden b; eigene Schleife nach der
            // Suche, damit die Hauptschleife unverändert bleibt (ohne Filterstatistik entfällt sie).
            if F.Parity.skipsOddPairs {
                var skipped = 0
                var rejected = 0
                for a in first...last where a.isOdd {
                    let range = F.Bound.start(of: a, minimum: lowerBound)..<a
                    let odd = oddCount(in: range)
                    skipped += odd
                    // Jedes übersprungene b verwirft alle c darunter: Summe der b − lowerBound.
                    rejected += oddSum(in: range) - odd * lowerBound
                }
                countParitySkips(skipped, combinations: rejected, hooks: hooks)
            }
            // Gefundene primitive Ziegel; die übrigen zählt `RangeResult.onlyPrimitive` als ggT > 1.
            if hooks.countsFilterSteps { hooks.countFilter(.pairHit, times: bricks.count(where: \.isPrimitive)) }
            _ = hooks.finish(count: 0)
            return bricks
        }

        /// Prüft alle Partner b und dritten Kanten c einer größten Kante a.
        /// - Parameters:
        ///   - a: Größte Kante.
        ///   - bStart: Erster Partner b.
        ///   - bStep: Schrittweite für b, 2 bei ungeradem a mit Paritätsfilter.
        ///   - start: Kleinste zulässige Kante für b und c nach der Unterkante.
        ///   - lowerBound: Kleinste positive Kante des Suchvertrags.
        ///   - hooks: Add-ons; bei kurzen Schleifen ohne Prüfungen innerhalb der Kante.
        ///   - bricks: Gefundene Ziegel, werden ergänzt.
        /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
        @inline(__always)
        private static func scanPartners<H: SearchHooks, F: BruteForce.Filter>(
            of a: Edge, from bStart: Edge, by bStep: Int, start: Edge, lowerBound: Edge,
            hooks: H, filter: F.Type, into bricks: inout [Brick]
        ) throws {
            let aSide = Side(a)
            let aSquare = aSide.square
            for b in stride(from: bStart, to: a, by: bStep) {
                try hooks.partner(b - bStart, of: a - bStart)
                let bSide = Side(b)
                let bSquare = bSide.square
                guard hasPerfectFaceDiagonal(aSquare, bSquare, rejecting: b - lowerBound, filter: F.self, hooks: hooks) else { continue }

                countLowerBoundSkips(start - lowerBound, combinations: start - lowerBound, hooks: hooks)
                let cRange = start..<b
                let requiresEvenC = F.Parity.skipsOddPairs && (a.isOdd || b.isOdd)
                let cStep = requiresEvenC ? 2 : 1
                let cStart = requiresEvenC ? firstEven(in: cRange) : cRange.lowerBound

                // Je übersprungenem ungeradem c entfällt ein Paar mit zwei ungeraden Kanten.
                if requiresEvenC {
                    let skipped = oddCount(in: cRange)
                    countParitySkips(skipped, combinations: skipped, hooks: hooks)
                }
                guard let cStart else { continue }

                for c in stride(from: cStart, to: cRange.upperBound, by: cStep) {
                    try hooks.checkpoint(c - cStart)
                    let cSide = Side(c)
                    let cSquare = cSide.square
                    guard hasPerfectFaceDiagonal(aSquare, cSquare, rejecting: 1, filter: F.self, hooks: hooks) else { continue }
                    guard hasPerfectFaceDiagonal(bSquare, cSquare, rejecting: 1, filter: F.self, hooks: hooks) else { continue }
                    bricks.append(Brick(uncheckedA: aSide.value, b: bSide.value, c: cSide.value))
                }
            }
        }

        static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: EulerCore.Configuration, prepared: Void, hooks: H) throws -> RangeResult {
            RangeResult(largestEdgeRange: range, bricks: try scan(from: configuration.edges.lowerBound, to: configuration.edges.upperBound,
                                                                  options: configuration.options, largestEdges: range, hooks: hooks))
        }

        static func prepare(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns = .init()) throws -> RangeWorker {
            try makeFilterCountingWorker(configuration, addOns: addOns)
        }

        static func classifier(_ configuration: EulerCore.Configuration) throws -> CombinationClassifier {
            try BruteForce.Options.withFilter(configuration.options, Classify(minimum: configuration.edges.lowerBound))
        }

        /// Schicksalsberechnung, je Filtertyp spezialisiert.
        private struct Classify: BruteForce.FilterWork {
            let minimum: Edge

            func run<F: BruteForce.Filter>(_ filter: F.Type) -> CombinationClassifier {
                let minimum = minimum
                return CombinationClassifier(
                    pair: { a, b in DirectSearch.pairFate(a: a, b: b, minimum: minimum, filter: F.self) },
                    edge: { a, b, c in DirectSearch.edgeFate(a: a, b: b, c: c, minimum: minimum, filter: F.self) })
            }
        }

        /// Schicksal eines Paars (a, b) in der Prüfreihenfolge von `scan`: Unterkante, Parität,
        /// Flächendiagonale.
        /// - Parameters:
        ///   - a: Größte Kante.
        ///   - b: Mittlere Kante.
        ///   - minimum: Untergrenze aller Kanten.
        ///   - filter: Filtertyp der Suche.
        /// - Returns: Verwerfender Schritt oder nil bei ganzzahligem Paar.
        static func pairFate<F: BruteForce.Filter>(a: Edge, b: Edge, minimum: Edge, filter: F.Type)
            -> EulerCore.CombinationFate? {
            guard b >= F.Bound.start(of: a, minimum: minimum) else { return .lowerBound }
            guard F.Parity.allows(a, b) else { return .parity }
            return faceDiagonalFate(Side(a).square, Side(b).square, filter: F.self)
        }

        /// Schicksal der dritten Kante eines ganzzahligen Paars in der Prüfreihenfolge von
        /// `scanPartners`: Unterkante, Parität, dann (a, c) und (b, c).
        /// - Parameters:
        ///   - a: Größte Kante.
        ///   - b: Mittlere Kante; (a, b) ist ganzzahlig.
        ///   - c: Kleinste Kante, mindestens `minimum`.
        ///   - minimum: Untergrenze aller Kanten.
        ///   - filter: Filtertyp der Suche.
        /// - Returns: Erster verwerfender Schritt oder der Fund.
        static func edgeFate<F: BruteForce.Filter>(a: Edge, b: Edge, c: Edge, minimum: Edge, filter: F.Type)
            -> EulerCore.CombinationFate {
            guard c >= F.Bound.start(of: a, minimum: minimum) else { return .lowerBound }
            // Wie `requiresEvenC`: Bei ungeradem a oder b überspringt die Suche alle ungeraden c.
            if F.Parity.skipsOddPairs && (a.isOdd || b.isOdd) && c.isOdd { return .parity }
            let cSquare = Side(c).square
            if let rejected = faceDiagonalFate(Side(a).square, cSquare, filter: F.self) { return rejected }
            if let rejected = faceDiagonalFate(Side(b).square, cSquare, filter: F.self) { return rejected }
            return gcd(gcd(a, b), c) == 1 ? .brick : .nonPrimitive
        }

        /// Verwerfender Schritt einer Flächendiagonale wie in `hasPerfectFaceDiagonal`.
        /// - Returns: `.residue`, `.square` oder nil bei ganzzahliger Diagonale. Ein Überlauf, den die
        ///   Suche ohne Zählung verwirft, gilt als `.square`; bis `EulerCore.maximumEdge` tritt er nicht auf.
        private static func faceDiagonalFate<F: BruteForce.Filter>(_ lhsSquare: SquareSum, _ rhsSquare: SquareSum, filter: F.Type)
            -> EulerCore.CombinationFate? {
            let (sum, overflow) = lhsSquare.addingReportingOverflow(rhsSquare)
            guard !overflow else { return .square }
            guard F.Residue.allows(sum) else { return .residue }
            return perfectSquareRoot(sum) == nil ? .square : nil
        }

        /// Anzahl ungerader Werte im Bereich.
        @inline(__always) private static func oddCount(in range: Range<Edge>) -> Int {
            range.isEmpty ? 0 : range.upperBound / 2 - range.lowerBound / 2
        }

        /// Summe der ungeraden Werte im Bereich: die ungeraden Zahlen unter x summieren sich zu (x / 2)².
        @inline(__always) private static func oddSum(in range: Range<Edge>) -> Int {
            let upper = range.upperBound / 2
            let lower = range.lowerBound / 2
            return range.isEmpty ? 0 : upper * upper - lower * lower
        }

        /// Zählt per Schrittweite übersprungene Paare wie beim Seitenpaarweg als Kandidat und
        /// Paritätsablehnung; ohne Filterstatistik entfällt der Aufruf beim Einbetten.
        /// - Parameters:
        ///   - pairs: Übersprungene Paare.
        ///   - combinations: Damit verworfene Kantenkombinationen.
        ///   - hooks: Add-ons des Bereichs.
        @inline(__always) private static func countParitySkips<H: SearchHooks>(_ pairs: Int, combinations: Int, hooks: H) {
            hooks.countFilter(.candidate, times: pairs)
            hooks.countFilter(.parityRejected, times: pairs)
            hooks.countCombinations(.parity, combinations)
        }

        private static func firstEven(in range: Range<Edge>) -> Edge? {
            guard !range.isEmpty else { return nil }
            let first =
                range.lowerBound.isOdd ? range.lowerBound + 1 : range.lowerBound
            return first < range.upperBound ? first : nil
        }

        /// Prüft eine Flächendiagonale; die Hooks beobachten Residuenfilter und Quadratprüfung.
        /// - Parameters:
        ///   - lhsSquare: Quadrat der ersten Kante.
        ///   - rhsSquare: Quadrat der zweiten Kante.
        ///   - combinations: Kantenkombinationen, die eine Ablehnung verwirft (gewichtete Statistik).
        ///   - filter: Filtertyp.
        ///   - hooks: Add-ons des Bereichs.
        /// - Returns: true bei ganzzahliger Flächendiagonale.
        private static func hasPerfectFaceDiagonal<H: SearchHooks, F: BruteForce.Filter>(
            _ lhsSquare: SquareSum, _ rhsSquare: SquareSum, rejecting combinations: Int, filter: F.Type, hooks: H
        ) -> Bool {
            let (sum, sumOverflow) = lhsSquare.addingReportingOverflow(rhsSquare)
            guard !sumOverflow else { return false }
            hooks.countFilter(.candidate)
            guard F.Residue.allows(sum) else {
                hooks.countFilter(.residueRejected)
                hooks.countCombinations(.residue, combinations)
                return false
            }
            hooks.countFilter(.squareCheck)
            guard perfectSquareRoot(sum) != nil else {
                hooks.countCombinations(.square, combinations)
                return false
            }
            hooks.countFilter(.hit)
            return true
        }
    }
}

extension Int {
    fileprivate var isOdd: Bool { self & 1 == 1 }
}
