#if compiler(>=6.2)
/// Basis von `SearchPath`: Suchweg-Typen werden als Metatyp an Worker übergeben.
typealias SearchPathMetatype = SendableMetatype
#else
/// Basis von `SearchPath` für Swift 6.1 (Xcode 16), das `SendableMetatype` noch nicht kennt.
protocol SearchPathMetatype {}
#endif

/// Ein Suchweg: Verfahren und Ausführungsart mit eigener Bereichsfunktion.
///
/// Was ein Suchweg kann, steht nicht in einer handgeschriebenen Tabelle, sondern
/// folgt aus seinen Konformitäten zu den Fähigkeitsprotokollen. `EulerCore.Path`
/// beschreibt das öffentlich für Prüfung, CLI, GUI und Profil.
protocol SearchPath: SearchPathMetatype {
    /// Mathematisches Verfahren.
    static var algorithm: EulerCore.Algorithm { get }
    /// Ausführungsart.
    static var mode: EulerCore.Mode { get }
    /// Kurzbeschreibung für Hilfe und GUI.
    static var summary: String { get }
    /// Optionsachsen des Suchwegs; Standard: keine.
    static var optionAxes: [EulerCore.OptionAxis] { get }
    /// Name der Vorbereitungsphase für Fortschrittsanzeigen; Standard: „Suche vorbereiten“.
    static var preparationPhase: String { get }
    /// Name der Suchphase für Fortschrittsanzeigen; Standard: „Suche“.
    static var searchPhase: String { get }

    /// Ergebnis der einmaligen Vorbereitung je Lauf, z. B. primitive Paare.
    associatedtype Prepared: Sendable

    /// Einmalige Vorbereitung je Lauf; ohne eigene Vorbereitung `()`.
    /// - Parameter configuration: Geprüfte Suchkonfiguration mit vollständigen Optionen.
    /// - Returns: Vorbereitete Daten für alle Bereiche.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepareRun(_ configuration: EulerCore.Configuration) throws -> Prepared

    /// Sucht in einem Bereich größter Kanten; je Hook-Typ spezialisiert.
    /// - Parameters:
    ///   - range: Bereich der größten Kante.
    ///   - configuration: Geprüfte Suchkonfiguration.
    ///   - prepared: Ergebnis von `prepareRun`.
    ///   - hooks: Add-ons des Bereichs.
    /// - Returns: Bereichsergebnis ohne Filterstatistik; die ergänzt `makeFilterCountingWorker`.
    /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
    static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: EulerCore.Configuration, prepared: Prepared, hooks: H) throws -> RangeResult

    /// Bereitet die Bereichsfunktion einmal je Lauf vor.
    ///
    /// Jeder Suchweg ruft hier nur `makeWorker` auf, Suchwege mit `CountsFilterSteps`
    /// `makeFilterCountingWorker`. Die Anforderung bleibt je Typ,
    /// weil der Dispatcher über ein Existential aufruft: Nur ein Aufruf aus dem
    /// konkreten Typ heraus spezialisiert `makeWorker` und `scanRange` je Hook-Typ.
    /// - Parameters:
    ///   - configuration: Geprüfte Suchkonfiguration mit vollständigen Optionen.
    ///   - addOns: Add-on-Einstellungen.
    /// - Returns: Bereichsfunktion.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns) throws -> RangeWorker
}

/// Fähigkeit: zählt Tripel bzw. Seitenpaare (Add-on `tripletCount`).
protocol CountsTriplets: SearchPath {}
/// Fähigkeit: arbeitet mit einer Seitenpaartabelle (Add-on `sidePairCapacity`).
protocol UsesSidePairTable: SearchPath {}
/// Fähigkeit: meldet Filterschritte (Add-on `filterStatistics`).
protocol CountsFilterSteps: SearchPath {
    /// Zähler und Bezugsgrößen für diesen Suchweg.
    static var filterGroups: [EulerCore.FilterGroup] { get }
}
/// Fähigkeit: berechnet das Schicksal jeder Kantenkombination aus den eigenen Filterregeln,
/// ohne Suchlauf (`EulerCore.CombinationFates`).
protocol ClassifiesCombinations: SearchPath {
    /// Wählt die Regeln einmal je Suchauftrag.
    /// - Parameter configuration: Geprüfte Suchkonfiguration mit vollständigen Optionen.
    /// - Returns: Schicksal zu (a, b, c) mit a > b > c ≥ Untergrenze.
    /// - Throws: Nur, wenn die Auswahl der Regeln wirft; die Berechnung selbst wirft nicht.
    static func classifier(_ configuration: EulerCore.Configuration) throws
        -> @Sendable (Edge, Edge, Edge) -> EulerCore.CombinationFate
}
/// Fähigkeit: sucht selbst nur primitive Ziegel (Schnellpfad); sonst sucht der Weg alle
/// Ziegel und `SearchDispatcher` filtert die primitiven je Bereich.
protocol SearchesPrimitiveBricks: SearchPath {}
/// Fähigkeit: bevorzugter Weg seines Verfahrens (Standard bei fehlender Ausführungsart);
/// gemessen der schnellste, genau ein Suchweg je Verfahren.
protocol PreferredSearchPath: SearchPath {}
/// Fähigkeit: unabhängige Referenz. Mit `referenceOptions` prüft der Weg jede Kombination
/// ohne Vorfilter; Prüfungen mit diesen Optionen tragen das Siegel „Referenz“.
protocol ReferenceSearchPath: SearchPath {
    /// Optionen, unter denen der Weg als Referenz gilt.
    static var referenceOptions: EulerCore.Options { get }
}

extension SearchPath {
    static var optionAxes: [EulerCore.OptionAxis] { [] }
    static var preparationPhase: String { "Suche vorbereiten" }
    static var searchPhase: String { "Suche" }

    /// Gemeinsame Hook-Auswahl aller Suchwege, einmal je Lauf.
    ///
    /// Ohne Add-ons `NoHooks`, sonst `AddOns.RuntimeHooks`. Beide Varianten
    /// werden getrennt für `scanRange` spezialisiert.
    /// - Parameters:
    ///   - configuration: Geprüfte Suchkonfiguration.
    ///   - addOns: Add-on-Einstellungen.
    /// - Returns: Bereichsfunktion.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    @inline(__always)
    static func makeWorker(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns) throws -> RangeWorker {
        try Task.checkCancellation()
        let prepared = try prepareRun(configuration)
        guard addOns.enabled else {
            return { range in try scanRange(range, configuration: configuration, prepared: prepared, hooks: NoHooks()) }
        }
        return { range in try scanRange(range, configuration: configuration, prepared: prepared, hooks: AddOns.RuntimeHooks(addOns, range: range)) }
    }

    /// Öffentliche Beschreibung, abgeleitet aus den Konformitäten.
    static var descriptor: EulerCore.Path {
        var addOns: Set<EulerCore.AddOn> = Set(EulerCore.AddOn.allCases.filter(\.isGeneral))
        if Self.self is any CountsTriplets.Type { addOns.insert(.tripletCount) }
        if Self.self is any UsesSidePairTable.Type { addOns.insert(.sidePairCapacity) }
        let counting = Self.self as? any CountsFilterSteps.Type
        if counting != nil { addOns.insert(.filterStatistics) }
        return EulerCore.Path(algorithm: algorithm, mode: mode, summary: summary, options: optionAxes,
                               filterGroups: counting?.filterGroups ?? [], addOns: addOns,
                               searchesPrimitiveBricks: Self.self is any SearchesPrimitiveBricks.Type,
                               isPreferred: Self.self is any PreferredSearchPath.Type,
                               referenceOptions: (Self.self as? any ReferenceSearchPath.Type)?.referenceOptions,
                               classifiesCombinations: Self.self is any ClassifiesCombinations.Type,
                               preparationPhase: preparationPhase, searchPhase: searchPhase)
    }
}

extension CountsFilterSteps {
    /// Wählt einmal je Lauf den Worker mit Filterstatistik, sofern sie aktiv ist.
    /// - Parameters:
    ///   - configuration: Geprüfte Suchkonfiguration.
    ///   - addOns: Add-on-Einstellungen.
    /// - Returns: Bereichsfunktion mit der passenden Hook-Spezialisierung.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    @inline(__always)
    static func makeFilterCountingWorker(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns) throws -> RangeWorker {
        guard addOns.enabled && addOns.filterStatistics else {
            return try makeWorker(configuration, addOns: addOns)
        }
        try Task.checkCancellation()
        let prepared = try prepareRun(configuration)
        return { range in
            let hooks = AddOns.FilterCountingHooks(AddOns.RuntimeHooks(addOns, range: range))
            return try scanRange(range, configuration: configuration, prepared: prepared, hooks: hooks)
                .with(filterStatistics: hooks.filterStatistics)
        }
    }
}

extension SearchPath where Prepared == Void {
    /// Suchwege ohne einmalige Vorbereitung.
    static func prepareRun(_ configuration: EulerCore.Configuration) throws {}
}

/// Alle Suchwege; ein weiterer Suchweg braucht nur einen Eintrag hier.
enum SearchPaths {
    /// Suchwege in fester Reihenfolge für Hilfe, Tabellen und GUI.
    static var all: [any SearchPath.Type] {
        [Euclid.DirectSearch.self, Euclid.SidePairSearch.self,
         BruteForce.DirectSearch.self, BruteForce.SidePairSearch.self,
         Gaussian.DirectSearch.self, Gaussian.SidePairSearch.self]
    }

    /// Suchweg-Typ zu Verfahren und Ausführungsart.
    /// - Parameters:
    ///   - algorithm: Verfahren.
    ///   - mode: Ausführungsart.
    /// - Returns: Typ oder nil.
    static func type(algorithm: EulerCore.Algorithm, mode: EulerCore.Mode) -> (any SearchPath.Type)? {
        all.first { $0.algorithm == algorithm && $0.mode == mode }
    }
}

extension EulerCore.FilterGroup {
    /// Paarprüfungen der dritten Fläche und gemeldete Ziegel.
    static let pairs = Self(title: nil, counters: [
        .init("Paarprüfungen", \.pairChecks, progress: true),
        .init("Treffer", \.pairHits, progress: true)
    ])

    /// Gemeinsame Zähler der Paritätsaufteilung, ergänzt um die Schritte der Paarquelle.
    static func primitive(_ skipped: [Counter]) -> Self {
        Self(title: "Primitiv", counters: skipped + [
            .init("Paarprüfungen gespart", \.primitiveSavedPairChecks, shareOf: [\.pairChecks, \.primitiveSavedPairChecks]),
            .init("ggT > 1 verworfen", \.nonPrimitiveHits)
        ])
    }

    /// Suchwege, die sowohl größte Kanten als auch einzelne Partner überspringen.
    static let skippedEdgesAndPairs = primitive([
        .init("Kanten übersprungen", \.primitiveSkippedEdges),
        .init("Paare ≡ 2 (mod 4)", \.primitiveSkippedPairs)
    ])
}
