extension Euclid {
    /// Seitenpaarsuche durch Skalieren primitiver Euklid-Paare.
    enum SidePairSearch: CountsTriplets, UsesSidePairTable, CountsFilterSteps, SearchesPrimitiveBricks, PreferredSearchPath {
        static let filterGroups: [EulerCore.FilterGroup] = [
            .pairs, .primitive([.init("Skalierungen ≡ 2 (mod 4)", \.primitiveSkippedPairs)])
        ]
        static let algorithm = EulerCore.Algorithm.euclid
        static let mode = EulerCore.Mode.sidePairs
        static let summary = "MN-Seitenpaare mit gemeinsamer Ziegelsuche"
        static let preparationPhase = "Primitive Seitenpaare erzeugen"
        static let searchPhase = "Skalieren und Suchen"
        static var optionAxes: [EulerCore.OptionAxis] { Euclid.Options.axes }

        /// Primitive Paare je Erzeugungsquelle.
        private struct PrimitivePairsWork: Euclid.PrimitiveSourceWork {
            let maxEdge: Edge
            func run<S: Euclid.PrimitiveLegPairSource>(_ source: S.Type) throws -> [LegPair] {
                try primitivePairs(maxEdge: maxEdge, source: source)
            }
        }

        /// Sammelt primitive Kathetenpaare aus einer Erzeugungsquelle `S`.
        /// - Parameters:
        ///   - maxEdge: Größte erlaubte Kathete.
        ///   - source: Quelle der primitiven Paare.
        /// - Returns: Primitive Paare mit größerer Kathete `≤ maxEdge` in Quellenreihenfolge.
        /// - Throws: `CancellationError` bei Task-Abbruch.
        static func primitivePairs<S: Euclid.PrimitiveLegPairSource>(maxEdge: Edge, source: S.Type) throws -> [LegPair] {
            var pairs: [LegPair] = []
            // Die Kappe begrenzt die Vorabbelegung für primitive Paare.
            pairs.reserveCapacity(min(maxEdge / 5, 1_000_000))
            try S.forEachPrimitive(maxEdge: maxEdge) { pair in
                if pair.high.value <= maxEdge { pairs.append(pair) }
            }
            return pairs
        }

        /// Sucht in einem Bereich größter Kanten.
        /// - Parameters:
        ///   - configuration: Globale Suchgrenzen und Einstellungen.
        ///   - largestEdges: Bereich der größten Kante.
        ///   - primitives: Einmalig vorbereitete primitive Kathetenpaare.
        ///   - hooks: Add-ons; `NoHooks` ergibt die Grundfunktion.
        /// - Returns: Anzahl der Seitenpaare, sofern gezählt, und Ziegel ohne festgelegte Reihenfolge.
        /// - Throws: CancellationError bei Task-Abbruch, sofern die Hooks ihn prüfen.
        static func searchSidePairs<H: SearchHooks>(configuration: EulerCore.Configuration, largestEdges: ClosedRange<Edge>, primitives: [LegPair], hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
            try scan(minimum: configuration.edges.lowerBound, largestEdges: largestEdges, primitives: primitives, hooks: hooks)
        }

        /// Skaliert die primitiven Paare in den Bereich der größten Kante; Skalierungen
        /// `k ≡ 2 (mod 4)` erzeugen eine Kathete `≡ 2 (mod 4)` und entfallen.
        /// - Parameters:
        ///   - minimum: Kleinste erlaubte Kathete.
        ///   - largestEdges: Bereich der größten Kante.
        ///   - primitives: Primitive Kathetenpaare.
        ///   - hooks: Add-ons; die Tripelzahl zählt die eingetragenen Paare.
        /// - Returns: Anzahl eingetragener Paare, sofern gezählt, und primitive Ziegel.
        /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
        private static func scan<H: SearchHooks>(minimum: Edge, largestEdges: ClosedRange<Edge>, primitives: [LegPair], hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
            var table = SidePairTable(range: largestEdges)
            for (index, pair) in primitives.enumerated() {
                try hooks.step(index, of: primitives.count)
                guard pair.high.value <= largestEdges.upperBound else { continue }
                let first = (largestEdges.lowerBound - 1) / pair.high.value + 1
                let last = largestEdges.upperBound / pair.high.value
                guard first <= last else { continue }
                for scale in first...last where scale & 3 != 2 {
                    let low = pair.low.value * scale
                    guard low >= minimum else { continue }
                    table.add(LegPair(high: pair.high.value * scale, low: low), reservation: hooks)
                }
                // Nur die Statistik benötigt die zusätzliche Division für die Untergrenze.
                if hooks.countsFilterSteps {
                    let lowest = max(first, (minimum - 1) / pair.low.value + 1)
                    if lowest <= last {
                        // k = 4j + 2 mit j von (lowest + 1) / 4 bis (last + 2) / 4 − 1.
                        let firstJ = (lowest + 1) / 4
                        let skipped = (last + 2) / 4 - firstJ
                        hooks.countFilter(.primitiveSkippedPair, times: skipped)
                        if skipped > 0 {
                            // Jedes Paar (k · high, k · low) verwirft k · low − minimum Kantenkombinationen;
                            // die k summieren sich zu 2 · skipped · (firstJ + lastJ + 1).
                            let lastJ = firstJ + skipped - 1
                            let scaleSum = 2 * skipped * (firstJ + lastJ + 1)
                            hooks.countCombinations(.primitive, pair.low.value * scaleSum - skipped * minimum)
                        }
                    }
                }
            }
            table.countFilterSteps(hooks)
            return (hooks.finish(count: table.count), table.bricks)
        }

        /// Primitive Paare einmal je Lauf, mit fester Abbruchprüfung.
        static func prepareRun(_ configuration: EulerCore.Configuration) throws -> [LegPair] {
            try configuration.withPrimitiveSource(PrimitivePairsWork(maxEdge: configuration.edges.upperBound))
        }

        static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: EulerCore.Configuration, prepared: [LegPair], hooks: H) throws -> RangeResult {
            let result = try searchSidePairs(configuration: configuration, largestEdges: range, primitives: prepared, hooks: hooks)
            return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
        }

        static func prepare(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns = .init()) throws -> RangeWorker {
            try makeFilterCountingWorker(configuration, addOns: addOns)
        }
    }
}
