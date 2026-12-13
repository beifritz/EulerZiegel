/// Ein Suchweg: Verfahren und Ausführungsart mit eigener Bereichsfunktion.
///
/// Was ein Suchweg kann, steht nicht in einer handgeschriebenen Tabelle, sondern
/// folgt aus seinen Konformitäten zu den Fähigkeitsprotokollen. `BrickSearchPath`
/// beschreibt das öffentlich für Prüfung, CLI, GUI und Profil.
protocol SearchPath {
    /// Mathematisches Verfahren.
    static var algorithm: BrickSearchAlgorithm { get }
    /// Ausführungsart.
    static var mode: BrickSearchMode { get }
    /// Kurzbeschreibung für Hilfe und GUI.
    static var summary: String { get }
    /// Optionsachsen des Suchwegs; Standard: keine.
    static var optionAxes: [BrickSearchOptionAxis] { get }

    /// Bereitet die Bereichsfunktion einmal je Lauf vor.
    /// - Parameters:
    ///   - configuration: Geprüfte Suchkonfiguration mit vollständigen Optionen.
    ///   - addOns: Add-on-Einstellungen.
    /// - Returns: Bereichsfunktion.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns) throws -> RangeWorker
}

/// Fähigkeit: zählt Tripel bzw. Seitenpaare (Add-on `tripletCount`).
protocol CountsTriplets: SearchPath {}
/// Fähigkeit: arbeitet mit einer Seitenpaartabelle (Add-on `sidePairCapacity`).
protocol UsesSidePairTable: SearchPath {}
/// Fähigkeit: meldet Filterschritte (Add-on `filterStatistics`).
protocol CountsFilterSteps: SearchPath {}

extension SearchPath {
    static var optionAxes: [BrickSearchOptionAxis] { [] }

    /// Öffentliche Beschreibung, abgeleitet aus den Konformitäten.
    static var descriptor: BrickSearchPath {
        var addOns: Set<BrickSearchAddOn> = Set(BrickSearchAddOn.allCases.filter(\.isGeneral))
        if Self.self is any CountsTriplets.Type { addOns.insert(.tripletCount) }
        if Self.self is any UsesSidePairTable.Type { addOns.insert(.sidePairCapacity) }
        if Self.self is any CountsFilterSteps.Type { addOns.insert(.filterStatistics) }
        return BrickSearchPath(algorithm: algorithm, mode: mode, summary: summary, options: optionAxes, addOns: addOns)
    }
}

/// Alle Suchwege; ein weiterer Suchweg braucht nur einen Eintrag hier.
enum SearchPaths {
    /// Suchwege in fester Reihenfolge für Hilfe, Tabellen und GUI.
    static var all: [any SearchPath.Type] {
        [EuclidDirectSearch.self, EuclidSidePairSearch.self,
         BruteForceDirectSearch.self, BruteForceSidePairSearch.self,
         GaussianDirectSearch.self, GaussianSidePairSearch.self]
    }

    /// Suchweg-Typ zu Verfahren und Ausführungsart.
    /// - Parameters:
    ///   - algorithm: Verfahren.
    ///   - mode: Ausführungsart.
    /// - Returns: Typ oder nil.
    static func type(algorithm: BrickSearchAlgorithm, mode: BrickSearchMode) -> (any SearchPath.Type)? {
        all.first { $0.algorithm == algorithm && $0.mode == mode }
    }
}
