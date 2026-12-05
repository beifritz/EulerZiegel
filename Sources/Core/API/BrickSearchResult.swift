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
    }

    private let lock = NSLock()
    private let totalRanges: Int
    private var preparing = true
    private var searchTotal = 0.0
    private var completed = 0
    private var searchByRange: [Edge: Double] = [:]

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
        return Snapshot(isPreparing: preparing, searchFraction: min(1, searchTotal / Double(totalRanges)),
                        completedRanges: completed, totalRanges: totalRanges)
    }

    func prepared() {
        lock.lock()
        preparing = false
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
    /// In diesem Bereich gefundene Ziegel.
    public let bricks: [Brick]
    /// Zugeordnete Tripelanzahl; bei direkter Brute Force nil.
    public let tripletCount: Int?
}

/// Ziegel und die während desselben Suchlaufs erfasste Tripelanzahl.
public struct BrickSearchResult: Sendable {
    /// Kanonisch sortierte Euler-Ziegel ohne Duplikate.
    public let bricks: [Brick]

    /// Anzahl erzeugter Tripel einschließlich Skalierungen mit beiden Katheten im Suchbereich.
    /// Die Hypotenuse ist nicht durch den Kantenbereich begrenzt.
    /// Bei direkter Brute Force nil.
    /// Im SidePairs-Modus werden auch Brute-Force-Seitenpaare gezählt.
    public let tripletCount: Int?
}
