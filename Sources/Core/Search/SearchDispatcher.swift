/// Wählt den Suchweg und bereitet die Bereichsfunktion vor.
enum SearchDispatcher {
    /// Bereitet die Bereichsfunktion einmal pro Suchlauf vor.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen, Verfahren, Modus und Filter.
    ///   - progress: Optionaler gemeinsam genutzter Fortschritt.
    ///   - countTriplets: Ob die Tripelzahl erfasst werden soll.
    ///   - sidePairCapacity: Reservierte Plätze pro belegter Seitenpaarzeile.
    /// - Returns: Bereichsfunktion für den gewählten Suchweg.
    /// - Throws: CancellationError bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, progress: BrickSearchProgress? = nil, countTriplets: Bool = false, sidePairCapacity: Int = 0) throws -> RangeWorker {
        if configuration.mode == .sidePairs {
            switch configuration.algorithm {
            case .euclid: return try EuclidSidePairSearch.prepare(configuration, progress: progress, countTriplets: countTriplets, sidePairCapacity: sidePairCapacity)
            case .bruteForce: return try BruteForceSidePairSearch.prepare(configuration, progress: progress, countTriplets: countTriplets, sidePairCapacity: sidePairCapacity)
            case .gaussian: return try GaussianSidePairSearch.prepare(configuration, progress: progress, countTriplets: countTriplets, sidePairCapacity: sidePairCapacity)
            }
        }
        try Task.checkCancellation()
        switch configuration.algorithm {
            case .euclid:
                let prepared = try EuclidDirectSearch.prepare(
                    aStart: configuration.edges.lowerBound, aEnd: configuration.edges.upperBound
                )
                return { range in
                    let report: ((Double) -> Void)? = progress.map { progress in
                        { progress.update(range: range, fraction: $0) }
                    }
                    return try EuclidDirectSearch.scan(prepared, largestEdges: range,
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
                        progress: report
                    )
                    return RangeResult(largestEdgeRange: range, bricks: bricks)
                }
            case .gaussian:
                // Die Konfiguration lässt Gauß nur mit Seitenpaaren zu.
                preconditionFailure("Gauß unterstützt keinen direkten Modus")
            }
    }

}
