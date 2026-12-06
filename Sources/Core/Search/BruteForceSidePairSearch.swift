/// Seitenpaarsuche durch direkte Prüfung der Flächendiagonalen.
enum BruteForceSidePairSearch {
    /// Sucht in einem Bereich größter Kanten.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen und Einstellungen.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - progress: Optionale Rückmeldung des Arbeitsstands im Bereich.
    /// - Returns: Anzahl der Seitenpaare und Ziegel ohne festgelegte Reihenfolge.
    /// - Throws: CancellationError bei Task-Abbruch.
    static func searchSidePairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, progress: ((Double) -> Void)? = nil) throws -> (sidePairCount: Int, bricks: [Brick]) {
        var pairs = SidePairCollector.SidePairs(repeating: [], count: largestEdges.count)
        var bricks: [Brick] = []
        try findPairs(configuration: configuration, largestEdges: largestEdges,
                      pairs: &pairs, bricks: &bricks, progress: progress)
        return try SidePairCollector.finish(pairs: pairs, bricks: bricks, progress: progress)
    }

    /// Findet Seitenpaare durch direkte Prüfung ihrer Flächendiagonale.
    private static func findPairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, pairs: inout SidePairCollector.SidePairs, bricks: inout [Brick], progress: ((Double) -> Void)?) throws {
        let minimum = configuration.edges.lowerBound
        for a in largestEdges {
            try Task.checkCancellation()
            if (a - largestEdges.lowerBound) & 255 == 0 {
                progress?(Double(a - largestEdges.lowerBound) / Double(largestEdges.count))
            }
            guard minimum < a else { continue }
            let high = Side(a)
            let square = high.square
            for b in minimum..<a {
                guard configuration.filters.allowsParity(a, b) else { continue }
                let low = Side(b)
                let sum = square + low.square
                guard configuration.filters.allowsSquareCandidate(sum) else { continue }
                if perfectSquareRoot(sum) != nil {
                    SidePairCollector.addPair(high: high, low: low, firstEdge: largestEdges.lowerBound, pairs: &pairs, bricks: &bricks)
                }
            }
        }
    }

    /// Bereitet die Bereichsfunktion für den Suchlauf vor.
    /// - Parameters:
    ///   - configuration: Globale Suchkonfiguration.
    ///   - progress: Optionaler gemeinsam genutzter Fortschritt.
    /// - Returns: Bereichsfunktion für die direkte Paarprüfung.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, progress: BrickSearchProgress? = nil) throws -> RangeWorker {
        try Task.checkCancellation()
        return { range in
            let report: ((Double) -> Void)? = progress.map { progress in
                { progress.update(range: range, fraction: $0) }
            }
            let result = try searchSidePairs(configuration: configuration, largestEdges: range,
                                             progress: report)
            return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
        }
    }
}
