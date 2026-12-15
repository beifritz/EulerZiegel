/// Wählt den Suchweg und bereitet die Bereichsfunktion vor.
enum SearchDispatcher {
    /// Bereitet die Bereichsfunktion einmal pro Suchlauf vor.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen, Verfahren, Modus und Optionen.
    ///   - addOns: Add-on-Einstellungen; jeder Suchweg reicht sie an seine Hooks weiter.
    /// - Returns: Bereichsfunktion für den gewählten Suchweg.
    /// - Throws: CancellationError bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        guard let path = SearchPaths.type(algorithm: configuration.algorithm, mode: configuration.mode) else {
            preconditionFailure("Geprüfte Konfiguration ohne Suchweg")
        }
        let worker = try path.prepare(configuration, addOns: addOns)
        // Ohne Schnellpfad: volle Suche, primitive Ziegel einmal je Bereich herausfiltern.
        guard configuration.primitiveOnly && !(path is any SearchesPrimitiveBricks.Type) else { return worker }
        return { range in try await worker(range).onlyPrimitive() }
    }
}
