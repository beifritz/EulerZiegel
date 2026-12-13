import Foundation

/// Gemeinsamer, nebenläufig lesbarer Arbeitsstand eines Suchlaufs.
public final class BrickSearchProgress: @unchecked Sendable {
    /// Momentaufnahme der getrennten Arbeitsstände.
    public struct Snapshot: Sendable {
        /// Die globale Vorbereitung ist noch nicht abgeschlossen.
        public let isPreparing: Bool
        /// Gleichgewichteter Arbeitsstand der Suche über alle Bereiche.
        public let searchFraction: Double
        /// Anzahl vollständig abgeschlossener Bereiche.
        public let completedRanges: Int
        /// Gesamtzahl der Bereiche einschließlich des letzten Teilbereichs.
        public let totalRanges: Int
        /// Verstrichene Zeit der Core-Suche und ihrer beiden Phasen.
        public let elapsed: Duration
        /// Dauer der Vorbereitung bis jetzt oder bis zum Phasenwechsel.
        public let preparationDuration: Duration
        /// Dauer der Bereichssuche; nil, solange sie nicht begonnen hat.
        public let searchDuration: Duration?
    }

    private let lock = NSLock()
    private let totalRanges: Int
    private var preparing = true
    private var searchTotal = 0.0
    private var completed = 0
    private var searchByRange: [Edge: Double] = [:]
    private var startedAt: ContinuousClock.Instant?
    private var preparedAt: ContinuousClock.Instant?
    private var endedAt: ContinuousClock.Instant?

    /// Erstellt einen Fortschrittsstand für eine geprüfte Konfiguration.
    /// - Parameter configuration: Suchbereich und Bereichsgröße.
    public init(configuration: BrickSearchConfiguration) {
        let count = configuration.edges.upperBound - configuration.edges.lowerBound + 1
        totalRanges = (count - 1) / configuration.rangeSize + 1
    }

    /// Liest eine konsistente Momentaufnahme.
    public func snapshot() -> Snapshot {
        lock.lock()
        defer { lock.unlock() }
        return makeSnapshot()
    }

    /// Liest den Arbeitsstand ohne auf gleichzeitige Fortschrittsmeldungen zu warten.
    /// - Returns: Momentaufnahme oder nil, falls der Arbeitsstand gerade verwendet wird.
    public func snapshotIfAvailable() -> Snapshot? {
        guard lock.try() else { return nil }
        defer { lock.unlock() }
        return makeSnapshot()
    }

    private func makeSnapshot() -> Snapshot {
        let end = endedAt ?? .now
        let start = startedAt ?? preparedAt ?? end
        let preparationEnd = preparedAt ?? end
        return Snapshot(isPreparing: preparing, searchFraction: min(1, searchTotal / Double(totalRanges)),
                        completedRanges: completed, totalRanges: totalRanges,
                        elapsed: start.duration(to: end), preparationDuration: start.duration(to: preparationEnd),
                        searchDuration: preparedAt.map { $0.duration(to: end) })
    }

    func started() {
        lock.lock()
        startedAt = .now
        lock.unlock()
    }

    func prepared() {
        lock.lock()
        preparing = false
        preparedAt = .now
        lock.unlock()
    }

    func ended() {
        lock.lock()
        if endedAt == nil { endedAt = .now }
        lock.unlock()
    }

    func update(range: ClosedRange<Edge>, fraction: Double) {
        lock.lock()
        defer { lock.unlock() }
        let value = min(1, max(0, fraction))
        let key = range.lowerBound
        let previous = searchByRange[key, default: 0]
        if value > previous {
            searchTotal += value - previous
            searchByRange[key] = value
        }
    }

    func finished(range: ClosedRange<Edge>) {
        lock.lock()
        completed += 1
        searchByRange.removeValue(forKey: range.lowerBound)
        lock.unlock()
    }
}

/// Ergebnis eines abgeschlossenen, disjunkten Suchbereichs.
public struct BrickSearchBatch: Sendable {
    /// Bereich der bearbeiteten größten Kanten.
    public let edges: ClosedRange<Edge>
    /// In diesem Bereich gefundene Ziegel ohne garantierte Reihenfolge.
    public let bricks: [Brick]
    /// Zugeordnete Tripelanzahl; nil bei abgeschalteter oder nicht verfügbarer Zählung.
    public let tripletCount: Int?
    /// Zählwerte der Brute-Force-Filter; nil bei abgeschalteter Statistik oder anderen Suchwegen.
    public let filterStatistics: BrickSearchFilterStatistics?
    /// Suchvertrag des Laufs; gleich für alle Batches eines Laufs.
    public let contract: BrickSearchContract

    init(edges: ClosedRange<Edge>, bricks: [Brick], tripletCount: Int?, filterStatistics: BrickSearchFilterStatistics? = nil, contract: BrickSearchContract) {
        self.edges = edges
        self.bricks = bricks
        self.tripletCount = tripletCount
        self.filterStatistics = filterStatistics
        self.contract = contract
    }
}

/// Beobachtete Arbeit der Brute-Force-Filter in einem Bereich.
///
/// Die Statistik verändert weder Filter noch Ergebnisse. Bei SidePairs gilt
/// `candidates == parityRejected + residueRejected + squareChecks` und
/// `hits` entspricht der Tripelzahl. Die Direktsuche überspringt Paritätsfälle
/// bereits per Schrittweite; sie zählt daher nur geprüfte Flächendiagonalen,
/// `parityRejected` bleibt dort 0.
public struct BrickSearchFilterStatistics: Sendable, Equatable {
    /// Betrachtete Kantenpaare.
    public var candidates = 0
    /// Vom Paritätsfilter verworfene Paare.
    public var parityRejected = 0
    /// Vom Residuenfilter verworfene Paare.
    public var residueRejected = 0
    /// Exakte Quadratprüfungen.
    public var squareChecks = 0
    /// Ganzzahlige Flächendiagonalen.
    public var hits = 0

    /// Erstellt eine leere Statistik.
    public init() {}

    /// Summiert die Statistiken zweier Bereiche.
    /// - Parameters:
    ///   - lhs: Erste Statistik.
    ///   - rhs: Zweite Statistik.
    /// - Returns: Feldweise Summe.
    public static func + (lhs: Self, rhs: Self) -> Self {
        var sum = lhs
        sum.candidates += rhs.candidates
        sum.parityRejected += rhs.parityRejected
        sum.residueRejected += rhs.residueRejected
        sum.squareChecks += rhs.squareChecks
        sum.hits += rhs.hits
        return sum
    }
}
