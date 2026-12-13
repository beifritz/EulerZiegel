/// Seitenpaarsuche durch direkte Prüfung der Flächendiagonalen.
enum BruteForceSidePairSearch: CountsTriplets, UsesSidePairTable, CountsFilterSteps {
    static let algorithm = BrickSearchAlgorithm.bruteForce
    static let mode = BrickSearchMode.sidePairs
    static let summary = "Brute-Force-Seitenpaare mit gemeinsamer Ziegelsuche"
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
        let (pairs, bricks) = try BruteForceOptions.withFilter(configuration.options, FindPairs(configuration: configuration, largestEdges: largestEdges, hooks: hooks))
        return (try hooks.finish(pairs: pairs), bricks)
    }

    /// Paarsuche eines Bereichs, je Filtertyp spezialisiert.
    private struct FindPairs<H: SearchHooks>: BruteForceFilterWork {
        let configuration: BrickSearchConfiguration
        let largestEdges: ClosedRange<Edge>
        let hooks: H

        func run<F: BruteForceFilter>(_ filter: F.Type) throws -> (SidePairCollector.SidePairs, [Brick]) {
            var pairs = SidePairCollector.SidePairs(repeating: [], count: largestEdges.count)
            var bricks: [Brick] = []
            try findPairs(configuration: configuration, largestEdges: largestEdges, pairs: &pairs, bricks: &bricks, hooks: hooks, filter: filter)
            return (pairs, bricks)
        }
    }

    /// Findet Seitenpaare durch direkte Prüfung ihrer Flächendiagonale; Filter als Typ `F`.
    private static func findPairs<H: SearchHooks, F: BruteForceFilter>(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, pairs: inout SidePairCollector.SidePairs, bricks: inout [Brick], hooks: H, filter: F.Type) throws {
        let minimum = configuration.edges.lowerBound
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
                    SidePairCollector.addPair(LegPair(high: a, low: b), firstEdge: largestEdges.lowerBound, pairs: &pairs, bricks: &bricks, hooks: hooks)
                }
            }
        }
    }

    /// Bereitet die Bereichsfunktion für den Suchlauf vor.
    ///
    /// Die Hook-Variante wird einmal je Lauf gewählt und getrennt spezialisiert.
    /// - Parameters:
    ///   - configuration: Globale Suchkonfiguration.
    ///   - addOns: Add-on-Einstellungen; ausgeschaltet läuft die Grundfunktion.
    /// - Returns: Bereichsfunktion für die direkte Paarprüfung.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try Task.checkCancellation()
        guard addOns.enabled else {
            return { range in
                let result = try searchSidePairs(configuration: configuration, largestEdges: range, hooks: NoHooks())
                return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
            }
        }
        guard addOns.filterStatistics else {
            return { range in
                let result = try searchSidePairs(configuration: configuration, largestEdges: range, hooks: RuntimeHooks(addOns, range: range))
                return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
            }
        }
        return { range in
            let hooks = FilterCountingHooks(RuntimeHooks(addOns, range: range))
            let result = try searchSidePairs(configuration: configuration, largestEdges: range, hooks: hooks)
            return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount,
                               filterStatistics: hooks.filterStatistics)
        }
    }
}
