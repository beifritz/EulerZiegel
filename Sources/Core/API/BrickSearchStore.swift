import Foundation

/// Abgeschlossene Bereiche größter Kanten einer Ergebnisablage.
///
/// Vollständigkeit ergibt sich aus diesen Grenzen, nicht aus einem festen Raster
/// oder einer Sortierreihenfolge der Ziegel.
public struct BrickSearchCoverage: Sendable, Equatable {
    /// Abgeschlossene Bereiche, aufsteigend und überlappungsfrei; angrenzende bleiben getrennt.
    public private(set) var ranges: [ClosedRange<Edge>] = []

    /// Erstellt eine leere Abdeckung.
    public init() {}

    /// Erstellt eine Abdeckung aus abgeschlossenen Bereichen in beliebiger Reihenfolge.
    /// - Parameter ranges: Abgeschlossene Bereiche größter Kanten.
    /// - Throws: `BrickSearchStoreError.overlappingRange` bei Überlappung.
    public init(_ ranges: [ClosedRange<Edge>]) throws {
        for range in ranges { try insert(range) }
    }

    /// Fügt einen abgeschlossenen Bereich hinzu.
    /// - Parameter range: Bereich größter Kanten.
    /// - Throws: `BrickSearchStoreError.overlappingRange`, wenn er einen vorhandenen Bereich schneidet.
    public mutating func insert(_ range: ClosedRange<Edge>) throws {
        let index = ranges.firstIndex { $0.lowerBound > range.upperBound } ?? ranges.endIndex
        if index > ranges.startIndex, ranges[index - 1].upperBound >= range.lowerBound {
            throw BrickSearchStoreError.overlappingRange(range)
        }
        ranges.insert(range, at: index)
    }

    /// Fehlende Bereiche innerhalb globaler Grenzen.
    /// - Parameter edges: Globale Grenzen der größten Kante.
    /// - Returns: Lücken aufsteigend; leer, wenn `edges` vollständig abgedeckt ist.
    public func missing(in edges: ClosedRange<Edge>) -> [ClosedRange<Edge>] {
        var next = edges.lowerBound
        var result: [ClosedRange<Edge>] = []
        for range in ranges where range.upperBound >= next {
            guard range.lowerBound <= edges.upperBound else { break }
            if next < range.lowerBound { result.append(next...(range.lowerBound - 1)) }
            next = range.upperBound + 1
        }
        if next <= edges.upperBound { result.append(next...edges.upperBound) }
        return result
    }
}

/// Abschlussstatus eines Laufs.
public enum BrickSearchRunStatus: String, Codable, Sendable {
    /// Der Lauf ist begonnen und noch nicht abgeschlossen (oder unerwartet beendet).
    case running
    /// Alle ausgewählten Bereiche wurden abgelegt.
    case finished
    /// Der Lauf wurde abgebrochen; gelieferte Bereiche bleiben gültig.
    case cancelled
    /// Der Lauf endete mit einem Fehler; gelieferte Bereiche bleiben gültig.
    case failed
}

/// Metadaten eines Suchlaufs in einer Ergebnisablage: Herkunft (Profil, Suchvertrag, Git-Stand) und Verlauf.
public struct BrickSearchRun: Sendable, Codable, Equatable, Identifiable {
    /// Laufkennung; abgelegte Bereiche verweisen darauf.
    public let id: UUID
    /// Name des verwendeten Profils.
    public let profileName: String
    /// Suchvertrag dieses Laufs einschließlich Core-Version.
    public let contract: BrickSearchContract
    /// Startzeitpunkt.
    public let startedAt: Date
    /// Git-Stand des ausführenden Builds; nil, wenn unbekannt.
    public let gitRevision: String?
    /// Bei einem Prüflauf die geprüfte Ergebnisreihe; nil bei einem Suchlauf.
    ///
    /// Ein Prüflauf trägt den Vertrag des Prüfverfahrens und legt keine Funde ab.
    public let checkedSeries: String?
    /// Dauer in Sekunden; nil, solange der Lauf nicht abgeschlossen ist.
    public var seconds: Double?
    /// Abschlussstatus.
    public var status: BrickSearchRunStatus

    /// Erstellt einen begonnenen Lauf.
    /// - Parameters:
    ///   - id: Laufkennung.
    ///   - profileName: Profilname.
    ///   - contract: Suchvertrag des Laufs.
    ///   - startedAt: Startzeitpunkt.
    ///   - gitRevision: Git-Stand des Builds; standardmäßig `EulerCore.gitRevision`.
    ///   - checkedSeries: Geprüfte Ergebnisreihe bei einem Prüflauf; nil bei einem Suchlauf.
    public init(id: UUID = UUID(), profileName: String, contract: BrickSearchContract, startedAt: Date = .now,
                gitRevision: String? = EulerCore.gitRevision, checkedSeries: String? = nil) {
        self.id = id
        self.profileName = profileName
        self.contract = contract
        self.startedAt = startedAt
        self.gitRevision = gitRevision
        self.checkedSeries = checkedSeries
        self.seconds = nil
        self.status = .running
    }
}

/// Fehler einer Ergebnisablage.
public enum BrickSearchStoreError: LocalizedError, Equatable, Sendable {
    /// Der Bestand gehört zu einem anderen Suchweg, anderen Optionen oder einer anderen Untergrenze.
    case incompatibleContract(stored: String, requested: String)
    /// Der Bereich überschneidet einen bereits abgelegten Bereich.
    case overlappingRange(ClosedRange<Edge>)
    /// Der Lauf ist der Ablage nicht bekannt.
    case unknownRun(UUID)
    /// Die abgelegten Daten widersprechen sich.
    case inconsistent(String)

    /// Verständliche Erklärung.
    public var errorDescription: String? {
        switch self {
        case .incompatibleContract(let stored, let requested):
            "Die Ablage gehört zu \(stored), angefragt ist \(requested); fortsetzbar nur bei gleichem Suchweg, gleichen Optionen und gleicher Untergrenze."
        case .overlappingRange(let range): "Bereich \(range.lowerBound)...\(range.upperBound) überschneidet einen abgelegten Bereich."
        case .unknownRun(let id): "Lauf \(id.uuidString) ist in der Ablage nicht bekannt."
        case .inconsistent(let reason): "Ablage widersprüchlich: \(reason)"
        }
    }
}

extension BrickSearchContract {
    /// Kennung der Ergebnisreihe: Suchweg, vollständige Optionen und Untergrenze, z. B.
    /// `euclid/side-pairs generator=mn ab 1`. Obergrenze und Core-Version gehören nicht dazu.
    public var series: String {
        let options = options.values.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        return "\(path) \(options.isEmpty ? "-" : options) ab \(lowerEdge)"
    }

    /// Ob ein Lauf mit diesem Vertrag einen Bestand des anderen fortsetzen kann.
    ///
    /// Ein Bereich größter Kanten hängt nur von Suchweg, Optionen und Untergrenze ab;
    /// die Obergrenze darf daher wachsen, die Core-Version wird je Lauf festgehalten.
    /// - Parameter other: Vertrag des Bestands.
    /// - Returns: Ob Suchweg, Optionen und Untergrenze übereinstimmen.
    public func canContinue(_ other: BrickSearchContract) -> Bool {
        path == other.path && options == other.options && lowerEdge == other.lowerEdge
    }
}

extension BrickSearchConfiguration {
    /// Dieselbe Suche, beschränkt auf die noch fehlenden Bereiche.
    /// - Parameter coverage: Bereits abgelegte Bereiche.
    /// - Returns: Konfiguration mit den Lücken als Auswahl; nil, wenn nichts fehlt.
    /// - Throws: `BrickSearchError` wie beim Initializer (praktisch nicht zu erwarten).
    public func remaining(after coverage: BrickSearchCoverage) throws -> BrickSearchConfiguration? {
        let missing = selection.flatMap { coverage.missing(in: $0) }
        guard !missing.isEmpty else { return nil }
        return try BrickSearchConfiguration(from: edges.lowerBound, to: edges.upperBound, algorithm: algorithm, mode: mode,
                                            options: options, workers: workers, rangeSize: rangeSize, selection: missing)
    }
}

/// Ergebnisablage für Läufe, abgeschlossene Bereiche und primitive Ziegel.
///
/// Der Core legt nur diesen Vertrag fest; Speichertechniken (Datei, SQL) liegen außerhalb.
/// Eine Ablage kann mehrere Ergebnisreihen enthalten (`BrickSearchContract.series`).
public protocol BrickSearchStore {
    /// Abgeschlossene Bereiche für einen Lauf mit diesem Vertrag.
    /// - Parameter contract: Vertrag des geplanten Laufs.
    /// - Returns: Abdeckung des Bestands; leer bei neuer Ablage.
    /// - Throws: Lesefehler der Ablage.
    func coverage(for contract: BrickSearchContract) throws -> BrickSearchCoverage

    /// Hält einen begonnenen Lauf fest.
    /// - Parameter run: Lauf mit Status `running`.
    /// - Throws: Bei nicht fortsetzbarem Vertrag oder Schreibfehlern.
    mutating func begin(_ run: BrickSearchRun) throws

    /// Legt einen abgeschlossenen Bereich mit seinen primitiven Ziegeln ab.
    /// - Parameters:
    ///   - batch: Bereichsergebnis aus `EulerCore.batches`.
    ///   - run: Kennung des laufenden Laufs.
    /// - Throws: Bei Überlappung, unbekanntem Lauf oder Schreibfehlern.
    mutating func record(_ batch: BrickSearchBatch, run: UUID) throws

    /// Schließt einen Lauf mit Dauer und Status ab.
    /// - Parameters:
    ///   - run: Laufkennung.
    ///   - seconds: Dauer in Sekunden.
    ///   - status: Abschlussstatus.
    /// - Throws: Bei unbekanntem Lauf oder Schreibfehlern.
    mutating func finish(run: UUID, seconds: Double, status: BrickSearchRunStatus) throws
}

/// Ergebnis der Prüfung eines abgelegten Bereichs durch ein anderes Verfahren.
///
/// Verglichen werden primitive Ziegel: `missing` fand der Prüfer, der Bestand nicht;
/// `extra` steht im Bestand, der Prüfer fand ihn nicht.
public struct BrickSearchCheck: Sendable, Equatable {
    /// Geprüfter Bereich größter Kanten; entspricht einem abgelegten Bereich.
    public let edges: ClosedRange<Edge>
    /// Anzahl primitiver Ziegel im Bestand.
    public let stored: Int
    /// Vom Prüfer gefunden, im Bestand fehlend; aufsteigend.
    public let missing: [Brick]
    /// Im Bestand, vom Prüfer nicht gefunden; aufsteigend.
    public let extra: [Brick]

    /// Ob Bestand und Prüfer übereinstimmen.
    public var isMatch: Bool { missing.isEmpty && extra.isEmpty }

    /// Vergleicht Bestand und Prüfergebnis eines Bereichs.
    /// - Parameters:
    ///   - edges: Geprüfter Bereich.
    ///   - stored: Primitive Ziegel im Bestand.
    ///   - found: Ziegel des Prüfers; skalierte werden ignoriert.
    public init(edges: ClosedRange<Edge>, stored: [Brick], found: [Brick]) {
        let storedSet = Set(stored)
        let foundSet = Set(found.filter(\.isPrimitive))
        self.edges = edges
        self.stored = storedSet.count
        self.missing = foundSet.subtracting(storedSet).sorted()
        self.extra = storedSet.subtracting(foundSet).sorted()
    }
}

/// Ergebnisablage, die Prüfläufe gegen ihren Bestand unterstützt.
public protocol BrickSearchCheckStore: BrickSearchStore {
    /// Abgelegte Bereiche einer Reihe ohne bestandene Prüfung durch dieses Prüfverfahren.
    /// - Parameters:
    ///   - series: Geprüfte Ergebnisreihe.
    ///   - checker: Vertrag des Prüfverfahrens; Suchweg und Optionen bestimmen „dieselbe Prüfung“.
    /// - Returns: Bereiche aufsteigend.
    /// - Throws: Bei unbekannter Reihe.
    func uncheckedRanges(series: String, checker: BrickSearchContract) throws -> [ClosedRange<Edge>]

    /// Primitive Ziegel einer Reihe in einem abgelegten Bereich.
    /// - Parameters:
    ///   - series: Ergebnisreihe.
    ///   - range: Abgelegter Bereich.
    /// - Returns: Ziegel aufsteigend.
    func storedBricks(series: String, in range: ClosedRange<Edge>) throws -> [Brick]

    /// Legt das Ergebnis eines geprüften Bereichs ab.
    /// - Parameters:
    ///   - check: Prüfergebnis.
    ///   - run: Kennung des laufenden Prüflaufs.
    mutating func record(_ check: BrickSearchCheck, run: UUID) throws
}

