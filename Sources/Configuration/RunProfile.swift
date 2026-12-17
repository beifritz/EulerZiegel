import EulerZiegelCore
import Foundation

/// Gemeinsames Laufprofil; fachliche Suchregeln gehören dem Core.
struct RunProfile: Codable, Equatable, Sendable {
    /// Suchweg und Suchvertrag; Dateiblock `search`.
    struct Search: Codable, Equatable, Sendable {
        var algorithm = EulerCore.Configuration.defaultAlgorithm
        var mode = EulerCore.Configuration.defaultMode
        /// Optionen des Suchwegs, z. B. `{"parity": "on"}`; fehlende Achsen nehmen den Standard.
        var options = EulerCore.Options()

        init(algorithm: EulerCore.Algorithm = EulerCore.Configuration.defaultAlgorithm,
             mode: EulerCore.Mode = EulerCore.Configuration.defaultMode, options: EulerCore.Options = [:]) {
            self.algorithm = algorithm
            self.mode = mode
            self.options = options
        }

        enum CodingKeys: String, CodingKey, CaseIterable { case algorithm, mode, options }

        /// Liest den Block; `algorithm` und `mode` sind Pflicht.
        /// - Parameter decoder: Decoder des Blocks `search`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "search")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            algorithm = try values.decode(EulerCore.Algorithm.self, forKey: .algorithm)
            mode = try values.decode(EulerCore.Mode.self, forKey: .mode)
            options = try values.decodeIfPresent(EulerCore.Options.self, forKey: .options) ?? [:]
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
                    throw ProfileError(message: "Ungültiger Bereich '\(item)'; erwartet z. B. 201-300,801-1000.")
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

    /// Bereiche, kleinste Kante und Parallelisierung; Dateiblock `run`.
    ///
    /// `ranges` wählt Bereiche der größten Kante `a`; die übrigen Kanten sind nur durch
    /// `minEdge` (kleinste Kante `c`, Standard 1) begrenzt.
    struct Run: Codable, Equatable, Sendable {
        /// Bereiche größter Kanten, aufsteigend und ohne Überlappung.
        var ranges: [EdgeRange] = [EdgeRange(start: 1, end: 1_000)]
        /// Untergrenze aller Kanten (`c ≥ minEdge`); bestimmt die Ergebnisreihe, Standard 1.
        var minEdge: Edge = 1
        var workers = EulerCore.Configuration.defaultWorkers
        var rangeSize = EulerCore.Configuration.defaultRangeSize

        init(ranges: [EdgeRange] = [EdgeRange(start: 1, end: 1_000)], minEdge: Edge = 1,
             workers: Int = EulerCore.Configuration.defaultWorkers, rangeSize: Int = EulerCore.Configuration.defaultRangeSize) {
            self.ranges = ranges
            self.minEdge = minEdge
            self.workers = workers
            self.rangeSize = rangeSize
        }

        enum CodingKeys: String, CodingKey, CaseIterable { case ranges, minEdge, workers, rangeSize }

        /// Liest den Block; `ranges` ist Pflicht.
        /// - Parameter decoder: Decoder des Blocks `run`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "run")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            ranges = try values.decode([EdgeRange].self, forKey: .ranges)
            // `contains` + `decode`: ein explizites null ist ungültig statt Default.
            minEdge = try values.contains(.minEdge) ? values.decode(Edge.self, forKey: .minEdge) : 1
            workers = try values.contains(.workers) ? values.decode(Int.self, forKey: .workers) : EulerCore.Configuration.defaultWorkers
            rangeSize = try values.contains(.rangeSize) ? values.decode(Int.self, forKey: .rangeSize) : EulerCore.Configuration.defaultRangeSize
        }

        /// Schreibt `minEdge` nur abweichend von 1.
        /// - Parameter encoder: Encoder des Blocks `run`.
        /// - Throws: EncodingError.
        func encode(to encoder: any Encoder) throws {
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode(ranges, forKey: .ranges)
            if minEdge != 1 { try values.encode(minEdge, forKey: .minEdge) }
            try values.encode(workers, forKey: .workers)
            try values.encode(rangeSize, forKey: .rangeSize)
        }

        /// Umschließender Bereich größter Kanten für Anzeigen und Testmodelle.
        var span: ClosedRange<Edge> {
            (ranges.first?.start ?? minEdge)...(ranges.last?.end ?? minEdge)
        }

        /// Gewählte Bereiche größter Kanten; Reihenfolge, Überlappung und Grenzen prüft der Core.
        ///
        /// Nur `start ≤ end` wird hier geprüft, weil sonst kein `ClosedRange` entsteht.
        var selection: [ClosedRange<Edge>] {
            get throws {
                try ranges.map { range in
                    guard range.start <= range.end else {
                        throw ProfileError(message: "Bereich \(range): Anfang liegt über dem Ende.")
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
            throw ProfileError(message: "Bitte einen Profilnamen angeben.")
        }
        do {
            try coreAddOns().validate()
            let selection = try run.selection
            // Untergrenze aller Kanten ist `minEdge`; die Obergrenze folgt aus der Auswahl.
            return try EulerCore.Configuration(
                from: run.minEdge, to: selection.map(\.upperBound).max() ?? run.minEdge,
                algorithm: search.algorithm, mode: search.mode,
                options: search.options, workers: run.workers, rangeSize: run.rangeSize,
                selection: selection
            )
        } catch {
            throw ProfileError(message: error.localizedDescription)
        }
    }

    /// Prüft Dateimetadaten und lässt den Core die Suchwerte prüfen.
    /// - Throws: ProfileError bei ungültigem Profil.
    func validate() throws {
        _ = try configuration()
    }
}

extension RunProfile.Run {
    /// Weiches Ziel der Abstimmung und Obergrenze für die Einzelanzeige.
    static let preferredBatchLimit = 99

    /// Zählt Pakete je Auswahlintervall, da der Core an jeder Lücke neu beginnt.
    func batchCount(size: Int) -> Int? {
        guard size > 0, !ranges.isEmpty else { return nil }
        var previous = 0
        var count = 0
        for range in ranges {
            guard range.start > previous, range.start <= range.end,
                  range.end <= EulerCore.maximumEdge else { return nil }
            count += (range.end - range.start) / size + 1
            previous = range.end
        }
        return count
    }

    /// Übernimmt nur die Ausführungswerte für die tatsächlich anstehenden Bereiche.
    mutating func tune(for selection: [ClosedRange<Edge>], processors: Int) {
        guard !selection.isEmpty else { return }
        var pending = self
        pending.ranges = selection.map { RunProfile.EdgeRange(start: $0.lowerBound, end: $0.upperBound) }
        pending.suggestParallelism(processors: processors)
        workers = pending.workers
        rangeSize = pending.rangeSize
    }

    /// Schlägt Worker und Bereichsgröße vor (GUI-Automatik, CLI `--tune`).
    ///
    /// Kleine Läufe bleiben zusammen, größere werden auf etwa vier Pakete je aktivem
    /// Prozessor verteilt. Ungültige Bereiche lassen die Werte unverändert.
    /// - Parameter processors: Anzahl aktiver Prozessorkerne.
    mutating func suggestParallelism(processors: Int) {
        guard let edges = batchCount(size: 1) else { return }
        let cores = min(edges, max(1, processors))
        let target = (edges - 1) / (4 * cores) + 1
        rangeSize = min(edges, EulerCore.Configuration.defaultRangeSize, max(10_000, target))
        let limit = Self.preferredBatchLimit
        // Bei Lücken zählt jedes Reststück. Suche die kleinste passende Paketgröße,
        // höchstens die doppelte Standardgröße, um große Arbeitsmengen zu begrenzen.
        if 4 * cores <= limit, ranges.count <= limit, let count = batchCount(size: rangeSize), count > limit {
            var low = rangeSize + 1
            var high = min(edges, 2 * EulerCore.Configuration.defaultRangeSize)
            if let minimum = batchCount(size: high), minimum <= limit {
                while low < high {
                    let middle = low + (high - low) / 2
                    if let batches = batchCount(size: middle), batches <= limit {
                        high = middle
                    } else {
                        low = middle + 1
                    }
                }
                if let batches = batchCount(size: low), batches >= 4 * cores {
                    rangeSize = low
                }
            }
        }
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
            throw ProfileError(message: "Unbekanntes Feld in '\(block)': \(unknown.joined(separator: ", ")); erlaubt: \(known.joined(separator: ", ")).")
        }
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
