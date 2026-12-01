/// Wählt den Suchweg, bereitet die Bereichsfunktion vor und sammelt Ergebnisse.
enum SearchDispatcher {
    /// Wählt die Bereichsfunktion; Vorbereitungen erfolgen einmal bei erster Nachfrage.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen, Verfahren, Modus und Filter.
    ///   - parallel: Bereichsgröße und Workerlimit.
    /// - Returns: Nachfragegesteuerte Teilbereiche mit gemeinsamem Abbruchverhalten.
    static func ranges(_ configuration: BrickSearchConfiguration, parallel: RangeConfiguration, progress: BrickSearchProgress? = nil) -> RangeResults {
        if configuration.mode == .sidePairs {
            return sidePairRanges(configuration, parallel: parallel, progress: progress)
        }
        return RangeResults(edges: configuration.edges, parallel: parallel) {
            try Task.checkCancellation()
            switch configuration.algorithm {
            case .euclid:
                let prepared = try EuclidDirectSearch.prepare(
                    aStart: configuration.edges.lowerBound, aEnd: configuration.edges.upperBound,
                    filters: configuration.filters, checkCancellation: { try Task.checkCancellation() }
                )
                return { range in
                    try EuclidDirectSearch.scan(prepared, largestEdges: range,
                                               checkCancellation: { try Task.checkCancellation() },
                                               progress: { progress?.update(range: range, pairs: false, fraction: $0) })
                }
            case .bruteForce:
                return { range in
                    let bricks = try BruteForceDirectSearch.scan(
                        from: configuration.edges.lowerBound, to: configuration.edges.upperBound,
                        filters: configuration.filters, largestEdges: range,
                        checkCancellation: { try Task.checkCancellation() },
                        progress: { progress?.update(range: range, pairs: false, fraction: $0) }
                    )
                    return RangeResult(largestEdgeRange: range, bricks: bricks)
                }
            }
        }
    }

    /// Sammelt Ergebnisse und Counts disjunkter Bereiche.
    /// - Parameters:
    ///   - configuration: Globaler Suchbereich und Verfahren.
    ///   - parallel: Bereichsgröße und maximale Workerzahl.
    /// - Returns: Sortierte Ziegel und Seitenpaaranzahl einschließlich Skalierungen.
    /// - Throws: CancellationError bei Task-Abbruch.
    static func search(_ configuration: BrickSearchConfiguration, parallel: RangeConfiguration) async throws -> BrickSearchResult {
        var bricks: [Brick] = []
        var count = 0
        for try await result in SearchDispatcher.ranges(configuration, parallel: parallel) {
            bricks.append(contentsOf: result.bricks)
            count += result.sidePairCount
        }
        try Task.checkCancellation()
        return BrickSearchResult(bricks: bricks.sorted(), tripletCount: configuration.mode == .direct && configuration.algorithm == .bruteForce ? nil : count)
    }
}
