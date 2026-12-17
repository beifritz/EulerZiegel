/// Seitenpaarsuche durch direkte Prüfung der Flächendiagonalen.
enum BruteForceSidePairSearch: CountsTriplets, UsesSidePairTable, CountsFilterSteps, SearchesPrimitiveBricks, PreferredSearchPath {
    static let filterGroups: [BrickSearch.FilterGroup] = [
        .bruteForce,
        .init(title: nil, counters: [.init("Paarprüfungen", \.pairChecks), .init("Ziegel", \.pairHits)]),
        .skippedEdgesAndPairs
    ]
    static let algorithm = BrickSearch.Algorithm.bruteForce
    static let mode = BrickSearch.Mode.sidePairs
    static let summary = "Brute-Force-Seitenpaare mit gemeinsamer Ziegelsuche"
    static let searchPhase = "Seitenpaare und Suche"
    static var optionAxes: [BrickSearch.OptionAxis] { BruteForceOptions.axes }

    /// Sucht in einem Bereich größter Kanten.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen und Einstellungen; Filter gehören zum Suchvertrag.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - hooks: Add-ons des Bereichs. Nur `FilterCountingHooks` liefert die Filterstatistik.
    /// - Returns: Anzahl der Seitenpaare, sofern gezählt, und Ziegel ohne festgelegte Reihenfolge.
    /// - Throws: CancellationError bei Task-Abbruch, sofern die Hooks ihn prüfen.
    static func searchSidePairs<H: SearchHooks>(configuration: BrickSearch.Configuration, largestEdges: ClosedRange<Edge>, hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        // Filtertyp einmal je Bereich wählen; die innerste Schleife wird je Typ spezialisiert.
        try BruteForceOptions.withFilter(configuration.options, FindPairs(configuration: configuration, largestEdges: largestEdges, hooks: hooks))
    }

    /// Paarsuche eines Bereichs, je Filtertyp spezialisiert.
    private struct FindPairs<H: SearchHooks>: BruteForceFilterWork {
        let configuration: BrickSearch.Configuration
        let largestEdges: ClosedRange<Edge>
        let hooks: H

        /// Prüft je Kante alle kleineren Partner direkt auf eine ganzzahlige Flächendiagonale.
        ///
        /// Primitiv wie bei Gauß: Kanten `a ≡ 2 (mod 4)` entfallen, Partner `≡ 2 (mod 4)`
        /// werden nicht eingetragen.
        func run<F: BruteForceFilter>(_ filter: F.Type) throws -> (sidePairCount: Int?, bricks: [Brick]) {
            let minimum = configuration.edges.lowerBound
            var table = SidePairTable(range: largestEdges)
            for a in largestEdges {
                try hooks.step(a - largestEdges.lowerBound, of: largestEdges.count)
                if a & 3 == 2 { hooks.countFilter(.primitiveSkippedEdge); continue }
                guard minimum < a else { continue }
                let high = Side(a)
                let square = high.square
                let start = F.Bound.start(of: a, minimum: minimum)
                countLowerBoundSkips(start - minimum, hooks: hooks)
                for b in start..<a {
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
            table.countFilterSteps(hooks)
            return (hooks.finish(count: table.count), table.bricks)
        }
    }

    static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: BrickSearch.Configuration, prepared: Void, hooks: H) throws -> RangeResult {
        let result = try searchSidePairs(configuration: configuration, largestEdges: range, hooks: hooks)
        return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
    }

    static func prepare(_ configuration: BrickSearch.Configuration, addOns: BrickSearch.AddOns = .init()) throws -> RangeWorker {
        try makeFilterCountingWorker(configuration, addOns: addOns)
    }
}
