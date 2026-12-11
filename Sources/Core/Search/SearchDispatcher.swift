/// Wählt den Suchweg und bereitet die Bereichsfunktion vor.
enum SearchDispatcher {
    /// Bereitet die Bereichsfunktion einmal pro Suchlauf vor.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen, Verfahren, Modus und Filter.
    ///   - addOns: Add-on-Einstellungen; jeder Suchweg reicht sie an seine Hooks weiter.
    /// - Returns: Bereichsfunktion für den gewählten Suchweg.
    /// - Throws: CancellationError bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        switch (configuration.mode, configuration.algorithm) {
        case (.sidePairs, .euclid): try EuclidSidePairSearch.prepare(configuration, addOns: addOns)
        case (.sidePairs, .bruteForce): try BruteForceSidePairSearch.prepare(configuration, addOns: addOns)
        case (.sidePairs, .gaussian): try GaussianSidePairSearch.prepare(configuration, addOns: addOns)
        case (.direct, .euclid): try EuclidDirectSearch.prepare(configuration, addOns: addOns)
        case (.direct, .bruteForce): try BruteForceDirectSearch.prepare(configuration, addOns: addOns)
        case (.direct, .gaussian):
            // Die Konfiguration lässt Gauß nur mit Seitenpaaren zu.
            preconditionFailure("Gauß unterstützt keinen direkten Modus")
        }
    }
}
