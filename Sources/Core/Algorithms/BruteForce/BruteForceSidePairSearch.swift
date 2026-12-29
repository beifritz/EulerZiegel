import Foundation

extension BruteForce {
    /// Seitenpaarsuche durch direkte Prüfung der Flächendiagonalen.
    enum SidePairSearch: CountsTriplets, UsesSidePairTable, CountsFilterSteps, SearchesPrimitiveBricks, PreferredSearchPath {
        static let filterGroups: [EulerCore.FilterGroup] = [
            .bruteForce,
            .init(title: nil, counters: [.init("Paarprüfungen", \.pairChecks), .init("Ziegel", \.pairHits)]),
            .skippedEdgesAndPairs
        ]
        static let algorithm = EulerCore.Algorithm.bruteForce
        static let mode = EulerCore.Mode.sidePairs
        static let summary = String(localized: "Brute-Force-Seitenpaare mit gemeinsamer Ziegelsuche", bundle: #bundle)
        static let searchPhase = String(localized: "Seitenpaare und Suche", bundle: #bundle)
        static var optionAxes: [EulerCore.OptionAxis] { BruteForce.Options.axes }

        /// Sucht in einem Bereich größter Kanten.
        /// - Parameters:
        ///   - configuration: Globale Suchgrenzen und Einstellungen; Filter gehören zum Suchvertrag.
        ///   - largestEdges: Bereich der größten Kante.
        ///   - hooks: Add-ons des Bereichs. Nur `AddOns.FilterCountingHooks` liefert die Filterstatistik.
        /// - Returns: Anzahl der Seitenpaare, sofern gezählt, und Ziegel ohne festgelegte Reihenfolge.
        /// - Throws: CancellationError bei Task-Abbruch, sofern die Hooks ihn prüfen.
        static func searchSidePairs<H: SearchHooks>(configuration: EulerCore.Configuration, largestEdges: ClosedRange<Edge>, hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
            // Filtertyp einmal je Bereich wählen; die innerste Schleife wird je Typ spezialisiert.
            try BruteForce.Options.withFilter(configuration.options, FindPairs(configuration: configuration, largestEdges: largestEdges, hooks: hooks))
        }

        /// Paarsuche eines Bereichs, je Filtertyp spezialisiert.
        private struct FindPairs<H: SearchHooks>: BruteForce.FilterWork {
            let configuration: EulerCore.Configuration
            let largestEdges: ClosedRange<Edge>
            let hooks: H

            /// Prüft je Kante alle kleineren Partner direkt auf eine ganzzahlige Flächendiagonale.
            ///
            /// Primitiv wie bei Gauß: Kanten `a ≡ 2 (mod 4)` entfallen, Partner `≡ 2 (mod 4)`
            /// werden nicht eingetragen.
            func run<F: BruteForce.Filter>(_ filter: F.Type) throws -> (sidePairCount: Int?, bricks: [Brick]) {
                let minimum = configuration.edges.lowerBound
                var table = SidePairTable(range: largestEdges)
                for a in largestEdges {
                    try hooks.step(a - largestEdges.lowerBound, of: largestEdges.count)
                    if a & 3 == 2 { hooks.countFilter(.primitiveSkippedEdge); continue }
                    guard minimum < a else { continue }
                    let start = F.Bound.start(of: a, minimum: minimum)
                    BruteForce.countLowerBoundSkips(start - minimum, hooks: hooks)
                    // Kurze Partnerschleifen ohne Prüfungen innerhalb der Kante (`WithoutInnerChecks`).
                    if a - start > WithoutInnerChecks<H>.span {
                        try addPartners(of: a, from: start, hooks: hooks, filter: F.self, into: &table)
                    } else {
                        try addPartners(of: a, from: start, hooks: WithoutInnerChecks(base: hooks), filter: F.self, into: &table)
                    }
                }
                table.countFilterSteps(hooks)
                return (hooks.finish(count: table.count), table.bricks)
            }
        }

        /// Trägt alle primitiven Partner b einer größten Kante a mit ganzzahliger Flächendiagonale ein.
        /// - Parameters:
        ///   - a: Größte Kante, nicht `≡ 2 (mod 4)`.
        ///   - start: Erster Partner nach der Unterkante.
        ///   - hooks: Add-ons; bei kurzen Schleifen ohne Prüfungen innerhalb der Kante.
        ///   - table: Seitenpaartabelle des Bereichs, wird ergänzt.
        /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
        @inline(__always)
        private static func addPartners<H: SearchHooks, F: BruteForce.Filter>(
            of a: Edge, from start: Edge, hooks: H, filter: F.Type, into table: inout SidePairTable
        ) throws {
            let square = Side(a).square
            for b in start..<a {
                try hooks.partner(b - start, of: a - start)
                hooks.countFilter(.candidate)
                guard F.Parity.allows(a, b) else { hooks.countFilter(.parityRejected); continue }
                let low = Side(b)
                let sum = square + low.square
                guard F.Residue.allows(sum) else { hooks.countFilter(.residueRejected); continue }
                hooks.countFilter(.squareCheck)
                if perfectSquareRoot(sum) != nil {
                    hooks.countFilter(.hit)
                    if b & 3 == 2 { hooks.countFilter(.primitiveSkippedPair) } else { table.add(LegPair(high: a, low: b), reservation: hooks) }
                }
            }
        }

        static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: EulerCore.Configuration, prepared: Void, hooks: H) throws -> RangeResult {
            let result = try searchSidePairs(configuration: configuration, largestEdges: range, hooks: hooks)
            return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
        }

        static func prepare(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns = .init()) throws -> RangeWorker {
            try makeFilterCountingWorker(configuration, addOns: addOns)
        }
    }
}
