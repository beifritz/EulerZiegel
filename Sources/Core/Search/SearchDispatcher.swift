/// Wählt den Suchweg und bereitet die Bereichsfunktion vor.
enum SearchDispatcher {
    /// Bereitet die Bereichsfunktion einmal pro Suchlauf vor.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen, Verfahren, Modus und Filter.
    ///   - progress: Optionaler gemeinsam genutzter Fortschritt.
    ///   - countTriplets: Ob die Tripelzahl erfasst werden soll.
    /// - Returns: Bereichsfunktion für den gewählten Suchweg.
    /// - Throws: CancellationError bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, progress: BrickSearchProgress? = nil, countTriplets: Bool = false) throws -> RangeWorker {
        if configuration.mode == .sidePairs {
            switch configuration.algorithm {
            case .euclid: return try EuclidSidePairSearch.prepare(configuration, progress: progress, countTriplets: countTriplets)
            case .bruteForce: return try BruteForceSidePairSearch.prepare(configuration, progress: progress, countTriplets: countTriplets)
            }
        }
        try Task.checkCancellation()
        switch configuration.algorithm {
            case .euclid:
                let prepared = try EuclidDirectSearch.prepare(
                    aStart: configuration.edges.lowerBound, aEnd: configuration.edges.upperBound,
                    checkCancellation: { try Task.checkCancellation() }
                )
                return { range in
                    let report: ((Double) -> Void)? = progress.map { progress in
                        { progress.update(range: range, fraction: $0) }
                    }
                    return try EuclidDirectSearch.scan(prepared, largestEdges: range,
                                               checkCancellation: { try Task.checkCancellation() },
                                               progress: report, countTriplets: countTriplets)
                }
            case .bruteForce:
                return { range in
                    let report: ((Double) -> Void)? = progress.map { progress in
                        { progress.update(range: range, fraction: $0) }
                    }
                    let bricks = try BruteForceDirectSearch.scan(
                        from: configuration.edges.lowerBound, to: configuration.edges.upperBound,
                        filters: configuration.filters, largestEdges: range,
                        checkCancellation: { try Task.checkCancellation() },
                        progress: report
                    )
                    return RangeResult(largestEdgeRange: range, bricks: bricks)
                }
            }
    }

}
