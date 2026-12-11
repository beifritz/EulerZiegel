/// Wählt den Suchweg und bereitet die Bereichsfunktion vor.
enum SearchDispatcher {
    /// Bereitet die Bereichsfunktion einmal pro Suchlauf vor.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen, Verfahren, Modus und Filter.
    ///   - addOns: Add-on-Einstellungen; Gauß reicht sie an seine Hooks weiter,
    ///     die übrigen Suchwege erhalten die eingeschalteten Einzelwerte.
    /// - Returns: Bereichsfunktion für den gewählten Suchweg.
    /// - Throws: CancellationError bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        if configuration.mode == .sidePairs && configuration.algorithm == .gaussian {
            return try GaussianSidePairSearch.prepare(configuration, addOns: addOns)
        }
        let progress = addOns.enabled ? addOns.progress : nil
        let countTriplets = addOns.enabled && addOns.tripletCount
        let sidePairCapacity = addOns.enabled ? addOns.sidePairCapacity : 0
        if configuration.mode == .sidePairs {
            switch configuration.algorithm {
            case .euclid: return try EuclidSidePairSearch.prepare(configuration, progress: progress, countTriplets: countTriplets, sidePairCapacity: sidePairCapacity)
            case .bruteForce: return try BruteForceSidePairSearch.prepare(configuration, progress: progress, countTriplets: countTriplets, sidePairCapacity: sidePairCapacity)
            case .gaussian: preconditionFailure("Gauß wird oben vorbereitet")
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
