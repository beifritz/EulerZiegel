/// Seitenpaarsuche durch direkte Prüfung der Flächendiagonalen.
enum BruteForceSidePairSearch: CountsTriplets, UsesSidePairTable, CountsFilterSteps, PreferredSearchPath {
    static let algorithm = BrickSearchAlgorithm.bruteForce
    static let mode = BrickSearchMode.sidePairs
    static let summary = "Brute-Force-Seitenpaare mit gemeinsamer Ziegelsuche"
    static let searchPhase = "Seitenpaare und Suche"
    static var optionAxes: [BrickSearchOptionAxis] { BruteForceOptions.axes }

    /// Sucht in einem Bereich größter Kanten.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen und Einstellungen; Filter gehören zum Suchvertrag.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - hooks: Add-ons; `NoHooks` ergibt die Grundfunktion. Enthält danach die Filterstatistik.
    /// - Returns: Anzahl der Seitenpaare, sofern gezählt, und Ziegel ohne festgelegte Reihenfolge.
    /// - Throws: CancellationError bei Task-Abbruch, sofern die Hooks ihn prüfen.
    static func searchSidePairs<H: SearchHooks>(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        // Filtertyp einmal je Bereich wählen; die innerste Schleife wird je Typ spezialisiert.
        try BruteForceOptions.withFilter(configuration.options, FindPairs(configuration: configuration, largestEdges: largestEdges, hooks: hooks))
    }

    /// Paarsuche eines Bereichs, je Filtertyp spezialisiert.
    private struct FindPairs<H: SearchHooks>: BruteForceFilterWork {
        let configuration: BrickSearchConfiguration
        let largestEdges: ClosedRange<Edge>
        let hooks: H

        func run<F: BruteForceFilter>(_ filter: F.Type) throws -> (sidePairCount: Int?, bricks: [Brick]) {
            try SidePairTable.scan(largestEdges, source: BruteForcePairs<F>(minimum: configuration.edges.lowerBound, largestEdges: largestEdges), hooks: hooks)
        }
    }

    /// Paarquelle: findet Seitenpaare durch direkte Prüfung ihrer Flächendiagonale; Filter als Typ `F`.
    struct BruteForcePairs<F: BruteForceFilter>: SidePairSource {
        /// Kleinste erlaubte Kathete.
        let minimum: Edge
        /// Bereich der größten Kante.
        let largestEdges: ClosedRange<Edge>

        @inline(__always)
        func collect<H: SearchHooks>(into table: inout SidePairTable, hooks: H) throws {
            for a in largestEdges {
                try hooks.step(a - largestEdges.lowerBound, of: largestEdges.count)
                guard minimum < a else { continue }
                let high = Side(a)
                let square = high.square
                for b in minimum..<a {
                    hooks.countFilter(.candidate)
                    guard F.Parity.allows(a, b) else { hooks.countFilter(.parityRejected); continue }
                    let low = Side(b)
                    let sum = square + low.square
                    guard F.Residue.allows(sum) else { hooks.countFilter(.residueRejected); continue }
                    hooks.countFilter(.squareCheck)
                    if perfectSquareRoot(sum) != nil {
                        hooks.countFilter(.hit)
                        table.add(LegPair(high: a, low: b), hooks: hooks)
                    }
                }
            }
        }
    }

    static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: BrickSearchConfiguration, prepared: Void, hooks: H) throws -> RangeResult {
        let result = try searchSidePairs(configuration: configuration, largestEdges: range, hooks: hooks)
        return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
    }

    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try makeFilterCountingWorker(configuration, addOns: addOns)
    }
}
