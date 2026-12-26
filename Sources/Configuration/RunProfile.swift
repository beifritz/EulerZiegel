import EulerZiegelCore
import Foundation

/// Gemeinsames Laufprofil; fachliche Suchregeln gehören dem Core.
struct RunProfile: Codable, Equatable, Sendable {
    /// Grundprofil: Suchweg, Optionen und kleinste Kante bestimmen die Reihe; Dateiblock `search`.
    struct Search: Codable, Equatable, Sendable {
        var algorithm = EulerCore.Configuration.defaultAlgorithm
        var mode = EulerCore.Configuration.defaultMode
        /// Optionen des Suchwegs, z. B. `{"parity": "on"}`; fehlende Achsen nehmen den Standard.
        var options = EulerCore.Options()
        /// Untergrenze aller Kanten (`c ≥ minEdge`); gehört zur Reihe, Standard 1.
        var minEdge: Edge = 1

        init(algorithm: EulerCore.Algorithm = EulerCore.Configuration.defaultAlgorithm,
             mode: EulerCore.Mode = EulerCore.Configuration.defaultMode, options: EulerCore.Options = [:],
             minEdge: Edge = 1) {
            self.algorithm = algorithm
            self.mode = mode
            self.options = options
            self.minEdge = minEdge
        }

        enum CodingKeys: String, CodingKey, CaseIterable { case algorithm, mode, options, minEdge }

        /// Liest den Block; `algorithm` und `mode` sind Pflicht.
        /// - Parameter decoder: Decoder des Blocks `search`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "search")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            algorithm = try values.decode(EulerCore.Algorithm.self, forKey: .algorithm)
            mode = try values.decode(EulerCore.Mode.self, forKey: .mode)
            options = try values.decodeIfPresent(EulerCore.Options.self, forKey: .options) ?? [:]
            // `contains` + `decode`: ein explizites null ist ungültig statt Default.
            minEdge = try values.contains(.minEdge) ? values.decode(Edge.self, forKey: .minEdge) : 1
        }

        /// Schreibt `minEdge` nur abweichend von 1.
        /// - Parameter encoder: Encoder des Blocks `search`.
        /// - Throws: EncodingError.
        func encode(to encoder: any Encoder) throws {
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode(algorithm, forKey: .algorithm)
            try values.encode(mode, forKey: .mode)
            try values.encode(options, forKey: .options)
            if minEdge != 1 { try values.encode(minEdge, forKey: .minEdge) }
        }

        /// Beschreibung des gewählten Suchwegs; nil, wenn er nicht existiert.
        var path: EulerCore.Path? {
            EulerCore.Path.find(algorithm: algorithm, mode: mode)
        }
    }

    /// Ein ausgewählter Bereich größter Kanten, z. B. `{"start": 201, "end": 300}`.
    struct EdgeRange: Codable, Equatable, Sendable, CustomStringConvertible {
        var start: Edge
        var end: Edge

        init(start: Edge, end: Edge) {
            self.start = start
            self.end = end
        }

        enum CodingKeys: String, CodingKey, CaseIterable { case start, end }

        /// Liest einen Bereich; `start` und `end` sind Pflicht.
        /// - Parameter decoder: Decoder eines Eintrags in `run.ranges`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "run.ranges")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            start = try values.decode(Edge.self, forKey: .start)
            end = try values.decode(Edge.self, forKey: .end)
        }

        /// Textform wie bei `--ranges`, z. B. `201-300`.
        var description: String { "\(start)-\(end)" }

        /// Liest eine Bereichsliste wie `201-300,801-1000`; ein einzelner Wert `500` steht für `500-500`.
        /// - Parameter text: Durch Komma getrennte Bereiche.
        /// - Returns: Bereiche in der angegebenen Reihenfolge; Grenzen prüft der Core.
        /// - Throws: ProfileError bei unlesbaren Einträgen.
        static func list(_ text: String) throws -> [EdgeRange] {
            try text.split(separator: ",", omittingEmptySubsequences: false).map { item in
                let bounds = item.trimmingCharacters(in: .whitespaces).split(separator: "-", omittingEmptySubsequences: false)
                guard (1...2).contains(bounds.count), let start = Edge(bounds[0]), let end = Edge(bounds[bounds.count - 1]) else {
                    throw ProfileError(message: String(localized: "Ungültiger Bereich '\(item)'; erwartet z. B. 201-300,801-1000."))
                }
                return EdgeRange(start: start, end: end)
            }
        }
    }

    /// Eingabeformat einer Bereichsliste wie bei `--ranges`, z. B. `201-300,801-1000`.
    struct EdgeRangeListFormat: ParseableFormatStyle {
        var parseStrategy: Strategy { Strategy() }

        func format(_ value: [EdgeRange]) -> String {
            value.map(\.description).joined(separator: ",")
        }

        /// Liest die Liste über `EdgeRange.list`; Reihenfolge und Grenzen prüft der Core.
        struct Strategy: ParseStrategy {
            func parse(_ value: String) throws -> [EdgeRange] { try EdgeRange.list(value) }
        }
    }

    /// Ausführungsparameter: Bereiche und Parallelisierung; Dateiblock `run`.
    ///
    /// `ranges` wählt Bereiche der größten Kante `a`; die übrigen Kanten sind nur durch
    /// `search.minEdge` (kleinste Kante `c`, Standard 1) begrenzt.
    struct Run: Codable, Equatable, Sendable {
        /// Bereiche größter Kanten, aufsteigend und ohne Überlappung.
        var ranges: [EdgeRange] = [EdgeRange(start: 1, end: 1_000)]
        var workers = EulerCore.Configuration.defaultWorkers
        var rangeSize = EulerCore.Configuration.defaultRangeSize
        /// Task-Priorität: Vordergrund (Standard), Nebenher oder Hintergrund.
        var priority: EulerCore.Priority = .foreground
        /// Zeitbudget in Sekunden aktiver Laufzeit; nil ohne Budget. Ändert den Suchvertrag nicht.
        var timeLimit: Int?

        init(ranges: [EdgeRange] = [EdgeRange(start: 1, end: 1_000)],
             workers: Int = EulerCore.Configuration.defaultWorkers, rangeSize: Int = EulerCore.Configuration.defaultRangeSize,
             priority: EulerCore.Priority = .foreground, timeLimit: Int? = nil) {
            self.ranges = ranges
            self.workers = workers
            self.rangeSize = rangeSize
            self.priority = priority
            self.timeLimit = timeLimit
        }

        /// `minEdge` steht nur noch in früheren Profilen hier; `RunProfile` übernimmt es nach `search`.
        enum CodingKeys: String, CodingKey, CaseIterable { case ranges, minEdge, workers, rangeSize, priority, timeLimit }

        /// Liest den Block; `ranges` ist Pflicht.
        /// - Parameter decoder: Decoder des Blocks `run`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "run")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            ranges = try values.decode([EdgeRange].self, forKey: .ranges)
            // `contains` + `decode`: ein explizites null ist ungültig statt Default.
            workers = try values.contains(.workers) ? values.decode(Int.self, forKey: .workers) : EulerCore.Configuration.defaultWorkers
            rangeSize = try values.contains(.rangeSize) ? values.decode(Int.self, forKey: .rangeSize) : EulerCore.Configuration.defaultRangeSize
            priority = try values.contains(.priority) ? values.decode(EulerCore.Priority.self, forKey: .priority) : .foreground
            timeLimit = try values.contains(.timeLimit) ? values.decode(Int.self, forKey: .timeLimit) : nil
        }

        /// Schreibt `priority` nur abweichend von `foreground`, `timeLimit` nur, wenn gesetzt.
        /// - Parameter encoder: Encoder des Blocks `run`.
        /// - Throws: EncodingError.
        func encode(to encoder: any Encoder) throws {
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode(ranges, forKey: .ranges)
            try values.encode(workers, forKey: .workers)
            try values.encode(rangeSize, forKey: .rangeSize)
            if priority != .foreground { try values.encode(priority, forKey: .priority) }
            try values.encodeIfPresent(timeLimit, forKey: .timeLimit)
        }

        /// Umschließender Bereich größter Kanten für Anzeigen und Testmodelle.
        var span: ClosedRange<Edge> {
            (ranges.first?.start ?? 1)...(ranges.last?.end ?? 1)
        }

        /// Gewählte Bereiche größter Kanten; Reihenfolge, Überlappung und Grenzen prüft der Core.
        ///
        /// Nur `start ≤ end` wird hier geprüft, weil sonst kein `ClosedRange` entsteht.
        var selection: [ClosedRange<Edge>] {
            get throws {
                try ranges.map { range in
                    guard range.start <= range.end else {
                        throw ProfileError(message: String(localized: "Bereich \(range.start)–\(range.end): Anfang liegt über dem Ende."))
                    }
                    return range.start...range.end
                }
            }
        }

        /// Bereiche für Anzeigen, z. B. `201...300, 801...1.000`.
        var rangesText: String {
            ranges.map { "\($0.start.formatted(.number))...\($0.end.formatted(.number))" }.joined(separator: ", ")
        }
    }

    /// Add-on-Einstellungen; Dateiblock `addOns` mit allgemeinen und wegabhängigen Add-ons.
    struct AddOns: Codable, Equatable, Sendable {
        /// Add-ons aller Suchwege; Block `general`.
        struct General: Codable, Equatable, Sendable {
            /// Abbruchprüfung innerhalb eines Bereichs.
            var cancellation = true
            var progress = true
            /// Markiert Vorbereitung und Bereiche für Instruments; standardmäßig aus.
            var signposts = false

            init() {}

            enum CodingKeys: String, CodingKey, CaseIterable { case cancellation, progress, signposts }

            /// Liest den Block mit Defaults für fehlende Felder.
            /// - Parameter decoder: Decoder des Blocks `general`.
            /// - Throws: DecodingError bei ungültigen Werten; ProfileError bei unbekannten Feldern.
            init(from decoder: any Decoder) throws {
                try decoder.rejectUnknownKeys(CodingKeys.self, block: "addOns.general")
                let values = try decoder.container(keyedBy: CodingKeys.self)
                cancellation = try values.decodeIfPresent(Bool.self, forKey: .cancellation) ?? true
                progress = try values.decodeIfPresent(Bool.self, forKey: .progress) ?? true
                signposts = try values.decodeIfPresent(Bool.self, forKey: .signposts) ?? false
            }
        }

        /// Add-ons, die nur bestimmte Suchwege nutzen; Block `path`.
        /// Welche Suchwege sie unterstützen, beschreibt `EulerCore.Path.addOns`.
        struct Path: Codable, Equatable, Sendable {
            /// Tripel- bzw. Seitenpaarzählung.
            var tripletCount = true
            /// Reservierte Plätze je neu belegter Seitenpaarzeile; Standard 0 (aus), weil der
            /// Standardsuchweg gaussian/direct keine Seitenpaartabelle hat.
            var sidePairCapacity = 0
            /// Filterstatistik; standardmäßig aus.
            var filterStatistics = false

            init() {}

            enum CodingKeys: String, CodingKey, CaseIterable { case tripletCount, sidePairCapacity, filterStatistics }

            /// Liest den Block mit Defaults für fehlende Felder.
            /// - Parameter decoder: Decoder des Blocks `path`.
            /// - Throws: DecodingError bei ungültigen Werten; ProfileError bei unbekannten Feldern.
            init(from decoder: any Decoder) throws {
                try decoder.rejectUnknownKeys(CodingKeys.self, block: "addOns.path")
                let values = try decoder.container(keyedBy: CodingKeys.self)
                tripletCount = try values.decodeIfPresent(Bool.self, forKey: .tripletCount) ?? true
                sidePairCapacity = try values.decodeIfPresent(Int.self, forKey: .sidePairCapacity) ?? 0
                filterStatistics = try values.decodeIfPresent(Bool.self, forKey: .filterStatistics) ?? false
            }
        }

        /// Übergeordneter Schalter; aus läuft die Grundfunktion.
        var enabled = true
        var general = General()
        var path = Path()

        /// Erstellt die Standardeinstellungen.
        init() {}

        enum CodingKeys: String, CodingKey, CaseIterable { case enabled, general, path }

        /// Liest den Block mit Defaults für fehlende Felder.
        /// - Parameter decoder: Decoder des Blocks `addOns`.
        /// - Throws: DecodingError bei ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "addOns")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            enabled = try values.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
            general = try values.decodeIfPresent(General.self, forKey: .general) ?? General()
            path = try values.decodeIfPresent(Path.self, forKey: .path) ?? Path()
        }
    }

    var name = "Standard"
    var note = ""
    var search = Search()
    var run = Run()
    var addOns = AddOns()

    enum CodingKeys: String, CodingKey, CaseIterable { case name, note, search, run, addOns }

    /// Erstellt ein Profil aus Einzelwerten; fehlende Werte erhalten die Standards.
    init(name: String = "Standard", note: String = "", ranges: [EdgeRange] = [EdgeRange(start: 1, end: 1_000)],
         algorithm: EulerCore.Algorithm = EulerCore.Configuration.defaultAlgorithm,
         mode: EulerCore.Mode = EulerCore.Configuration.defaultMode,
         workers: Int = EulerCore.Configuration.defaultWorkers, rangeSize: Int = EulerCore.Configuration.defaultRangeSize,
         options: EulerCore.Options = [:], addOns: AddOns = AddOns()) {
        self.name = name
        self.note = note
        self.search = Search(algorithm: algorithm, mode: mode, options: options)
        self.run = Run(ranges: ranges, workers: workers, rangeSize: rangeSize)
        self.addOns = addOns
    }

    /// Übersetzt die Add-on-Einstellungen für den Core; einzige Stelle für CLI und GUI.
    /// - Parameters:
    ///   - progress: Fortschrittsobjekt, sofern Fortschritt erfasst wird.
    ///   - forceCancellation: Erzwingt die Abbruchprüfung, z. B. für die GUI.
    /// - Returns: Add-on-Einstellungen des Core.
    func coreAddOns(progress: EulerCore.Progress? = nil, forceCancellation: Bool = false) -> EulerCore.AddOns {
        EulerCore.AddOns(enabled: addOns.enabled, cancellation: forceCancellation || addOns.general.cancellation,
                          progress: progress, tripletCount: addOns.path.tripletCount,
                          sidePairCapacity: addOns.path.sidePairCapacity,
                          filterStatistics: addOns.path.filterStatistics, signposts: addOns.general.signposts)
    }

    /// Ob Fortschritt erfasst werden soll.
    var collectsProgress: Bool { addOns.enabled && addOns.general.progress }

    /// Übersetzt das Profil in einen unveränderlichen, geprüften Suchauftrag.
    /// - Returns: Suchkonfiguration für CLI und GUI.
    /// - Throws: ProfileError mit einer verständlichen Konfigurationsmeldung.
    func configuration() throws -> EulerCore.Configuration {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ProfileError(message: String(localized: "Bitte einen Profilnamen angeben."))
        }
        if let limit = run.timeLimit, limit <= 0 {
            throw ProfileError(message: String(localized: "Das Zeitbudget muss positiv sein (run.timeLimit in Sekunden)."))
        }
        do {
            try coreAddOns().validate()
            let selection = try run.selection
            // Untergrenze aller Kanten ist `search.minEdge`; die Obergrenze folgt aus der Auswahl.
            return try EulerCore.Configuration(
                from: search.minEdge, to: selection.map(\.upperBound).max() ?? search.minEdge,
                algorithm: search.algorithm, mode: search.mode,
                options: search.options, workers: run.workers, rangeSize: run.rangeSize,
                priority: run.priority, selection: selection
            )
        } catch {
            throw ProfileError(message: error.localizedDescription)
        }
    }

    /// Übernimmt das Grundprofil einer bestehenden Reihe, damit ein Suchlauf in dieser Reihe weiterrechnet.
    ///
    /// Gemeinsam für CLI (`--continue`) und GUI („Fortsetzen…“ in „Reihen“ und „Läufe“).
    /// - Parameters:
    ///   - path: Kennung des Suchwegs der Reihe, z. B. `brute-force/direct`.
    ///   - options: Optionen der Reihe.
    ///   - minEdge: Kleinste Kante der Reihe.
    ///   - series: Name der Reihe; die Konfiguration muss genau diese Reihe ergeben.
    ///   - ranges: Neue Auswahl; nil behält die bisherige.
    /// - Throws: ProfileError bei unbekanntem Suchweg, ungültiger Konfiguration oder wenn der
    ///   heutige Core die Optionen zu einer anderen Reihe vervollständigt (etwa Reihen aus der
    ///   Zeit vor einer Optionsachse); das Profil bleibt dann unverändert.
    mutating func continueSeries(path: String, options: EulerCore.Options, minEdge: Edge, series: String,
                                 ranges: [EdgeRange]? = nil) throws {
        guard let known = EulerCore.Path.all.first(where: { $0.id == path }) else {
            throw ProfileError(message: String(localized: "Suchweg \(path) der Reihe ist in dieser Version unbekannt."))
        }
        var profile = self
        profile.search = Search(algorithm: known.algorithm, mode: known.mode, options: options, minEdge: minEdge)
        if let ranges { profile.run.ranges = ranges }
        let computed = try profile.configuration().contract.series
        guard computed == series else {
            throw ProfileError(message: String(localized: "Reihe \(series) ist mit diesem Core nicht fortsetzbar; er rechnet \(computed)."))
        }
        self = profile
    }

    /// Prüft Dateimetadaten und lässt den Core die Suchwerte prüfen.
    /// - Throws: ProfileError bei ungültigem Profil.
    func validate() throws {
        _ = try configuration()
    }
}

extension RunProfile.Run {
    /// Zählt Pakete je Auswahlintervall, da der Core an jeder Lücke neu beginnt.
    func batchCount(size: Int) -> Int? {
        guard size > 0, !ranges.isEmpty else { return nil }
        var previous = 0
        var count = 0
        for range in ranges {
            guard range.start > previous, range.start <= range.end,
                  range.end <= EulerCore.maximumEdge else { return nil }
            count += EulerCore.Configuration.packageCount(in: range.start...range.end, size: size)
            previous = range.end
        }
        return count
    }

    /// Übernimmt nur die Ausführungswerte für die tatsächlich anstehenden Bereiche.
    mutating func tune(for selection: [ClosedRange<Edge>], processors: Int, limit: Int? = nil) {
        guard !selection.isEmpty else { return }
        var pending = self
        pending.ranges = selection.map { RunProfile.EdgeRange(start: $0.lowerBound, end: $0.upperBound) }
        pending.suggestParallelism(processors: processors, limit: limit)
        workers = pending.workers
        rangeSize = pending.rangeSize
    }

    /// Schlägt Worker und Bereichsgröße vor (GUI-Automatik, CLI `--tune`).
    ///
    /// Größere Läufe werden auf etwa vier Pakete je aktivem
    /// Prozessor verteilt. Ungültige Bereiche lassen die Werte unverändert.
    /// - Parameters:
    ///   - processors: Anzahl aktiver Prozessorkerne.
    ///   - limit: Optionale Obergrenze der Paketgröße, z. B. für Brute Force (`PackageTuning.limit(for:)`).
    mutating func suggestParallelism(processors: Int, limit: Int? = nil) {
        guard let edges = batchCount(size: 1) else { return }
        let cores = min(edges, max(1, processors))
        let target = (edges - 1) / (4 * cores) + 1
        if let limit {
            rangeSize = min(target, max(1, limit))
        } else {
            rangeSize = min(edges, EulerCore.Configuration.defaultRangeSize, max(10_000, target))
        }
        rangeSize = PackageTuning.roundedSize(rangeSize)
        workers = min(cores, batchCount(size: rangeSize) ?? 1)
    }
}

extension RunProfile {
    /// Liest das Profilformat mit Blöcken `search`, `run` und `addOns`.
    /// - Parameter decoder: Decoder der Profildatei.
    /// - Throws: DecodingError bei fehlenden Pflichtfeldern oder ungültigen Werten;
    ///   ProfileError bei unbekannten Feldern, z. B. aus früheren Formaten.
    init(from decoder: any Decoder) throws {
        try decoder.rejectUnknownKeys(CodingKeys.self, block: "Profil")
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.decode(String.self, forKey: .name)
        note = try values.decodeIfPresent(String.self, forKey: .note) ?? ""
        search = try values.decode(Search.self, forKey: .search)
        run = try values.decode(Run.self, forKey: .run)
        // Frühere Profile führen `minEdge` unter `run`; es gehört zur Reihe und wandert nach `search`.
        let legacy = try values.nestedContainer(keyedBy: Run.CodingKeys.self, forKey: .run)
        if legacy.contains(.minEdge) {
            guard !(try values.nestedContainer(keyedBy: Search.CodingKeys.self, forKey: .search).contains(.minEdge)) else {
                throw ProfileError(message: String(localized: "minEdge nur im Block search angeben, nicht zusätzlich in run."))
            }
            search.minEdge = try legacy.decode(Edge.self, forKey: .minEdge)
        }
        addOns = try values.decodeIfPresent(AddOns.self, forKey: .addOns) ?? AddOns()
    }
}

/// Beliebiger Feldname, um unbekannte Felder eines Blocks zu finden.
private struct AnyCodingKey: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }
    init(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
}

extension Decoder {
    /// Lehnt Felder ab, die der Block nicht kennt; Tippfehler und frühere Formate fallen so auf.
    /// - Parameters:
    ///   - keys: Bekannte Felder des Blocks.
    ///   - block: Name des Blocks für die Fehlermeldung.
    /// - Throws: ProfileError mit den unbekannten und den erlaubten Feldern.
    func rejectUnknownKeys<Keys: CodingKey & CaseIterable>(_ keys: Keys.Type, block: String) throws {
        let known = keys.allCases.map(\.stringValue)
        let unknown = try container(keyedBy: AnyCodingKey.self).allKeys.map(\.stringValue)
            .filter { !known.contains($0) }.sorted()
        guard unknown.isEmpty else {
            throw ProfileError(message: String(localized: "Unbekanntes Feld in '\(block)': \(unknown.joined(separator: ", ")); erlaubt: \(known.joined(separator: ", "))."))
        }
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
