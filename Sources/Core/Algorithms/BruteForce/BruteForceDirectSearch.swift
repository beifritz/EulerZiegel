import Foundation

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
    enum DirectSearch: CountsFilterSteps, ReferenceSearchPath {
        static let filterGroups: [EulerCore.FilterGroup] = [
            .bruteForce, .init(title: "Primitiv", counters: [.init("ggT > 1 verworfen", \.nonPrimitiveHits)])
        ]
        static let algorithm = EulerCore.Algorithm.bruteForce
        static let mode = EulerCore.Mode.direct
        static let summary = String(localized: "Direkte Kantenkombinationen", bundle: #bundle)
        static var optionAxes: [EulerCore.OptionAxis] { BruteForce.Options.axes }
        /// Referenz nur ohne Vorfilter: Unterkante, Parität und Quadratreste aus.
        static var referenceOptions: EulerCore.Options {
            EulerCore.Options(Dictionary(uniqueKeysWithValues: BruteForce.Options.axes.map { ($0.key, "off") }))
        }

        /// Prüft Kantenkombinationen direkt und ruft die Abbruchprüfung auf.
        /// - Parameters:
        ///   - lowerBound: Kleinste positive Kante.
        ///   - upperBound: Größte Kante.
        ///   - options: Standard ist `lowerBound=on`, `parity=off`, `residues=off`.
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
                BruteForce.countLowerBoundSkips(start - lowerBound, hooks: hooks)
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
                for a in first...last where a.isOdd {
                    let start = F.Bound.start(of: a, minimum: lowerBound)
                    skipped += oddCount(in: start..<a)
                }
                countParitySkips(skipped, hooks: hooks)
            }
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
                guard hasPerfectFaceDiagonal(aSquare, bSquare, filter: F.self, hooks: hooks) else { continue }

                BruteForce.countLowerBoundSkips(start - lowerBound, hooks: hooks)
                let cRange = start..<b
                let requiresEvenC = F.Parity.skipsOddPairs && (a.isOdd || b.isOdd)
                let cStep = requiresEvenC ? 2 : 1
                let cStart = requiresEvenC ? firstEven(in: cRange) : cRange.lowerBound

                // Je übersprungenem ungeradem c entfällt ein Paar mit zwei ungeraden Kanten.
                if requiresEvenC { countParitySkips(oddCount(in: cRange), hooks: hooks) }
                guard let cStart else { continue }

                for c in stride(from: cStart, to: cRange.upperBound, by: cStep) {
                    try hooks.checkpoint(c - cStart)
                    let cSide = Side(c)
                    let cSquare = cSide.square
                    guard hasPerfectFaceDiagonal(aSquare, cSquare, filter: F.self, hooks: hooks) else { continue }
                    guard hasPerfectFaceDiagonal(bSquare, cSquare, filter: F.self, hooks: hooks) else { continue }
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

        /// Anzahl ungerader Werte im Bereich.
        @inline(__always) private static func oddCount(in range: Range<Edge>) -> Int {
            range.isEmpty ? 0 : range.upperBound / 2 - range.lowerBound / 2
        }

        /// Zählt per Schrittweite übersprungene Paare wie beim Seitenpaarweg als Kandidat und
        /// Paritätsablehnung; ohne Filterstatistik entfällt der Aufruf beim Einbetten.
        @inline(__always) private static func countParitySkips<H: SearchHooks>(_ pairs: Int, hooks: H) {
            hooks.countFilter(.candidate, times: pairs)
            hooks.countFilter(.parityRejected, times: pairs)
        }

        private static func firstEven(in range: Range<Edge>) -> Edge? {
            guard !range.isEmpty else { return nil }
            let first =
                range.lowerBound.isOdd ? range.lowerBound + 1 : range.lowerBound
            return first < range.upperBound ? first : nil
        }

        /// Prüft eine Flächendiagonale; die Hooks beobachten Residuenfilter und Quadratprüfung.
        private static func hasPerfectFaceDiagonal<H: SearchHooks, F: BruteForce.Filter>(_ lhsSquare: SquareSum, _ rhsSquare: SquareSum, filter: F.Type, hooks: H)
            -> Bool
        {
            let (sum, sumOverflow) = lhsSquare.addingReportingOverflow(rhsSquare)
            guard !sumOverflow else { return false }
            hooks.countFilter(.candidate)
            guard F.Residue.allows(sum) else { hooks.countFilter(.residueRejected); return false }
            hooks.countFilter(.squareCheck)
            guard perfectSquareRoot(sum) != nil else { return false }
            hooks.countFilter(.hit)
            return true
        }
    }
}

extension Int {
    fileprivate var isOdd: Bool { self & 1 == 1 }
}
