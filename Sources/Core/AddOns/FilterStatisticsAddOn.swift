/// Ergänzt beliebige Hooks um die Filterstatistik der Brute Force.
///
/// Als eigener Typ statt Laufzeitschalter: Schon eine nicht genommene
/// Verzweigung je Kandidat verlangsamte die innerste Schleife messbar
/// (BF/SidePairs 1…20.000 um etwa 50 %). Brute Force wählt diese Variante nur
/// bei eingeschalteter Statistik.
struct FilterCountingHooks<Base: SearchHooks>: SearchHooks {
    /// Hooks für alle übrigen Add-ons.
    let base: Base
    /// Zähler des Bereichs.
    private let counter = FilterCounter()

    /// Erstellt die Hooks mit leerer Statistik.
    /// - Parameter base: Hooks für alle übrigen Add-ons.
    init(_ base: Base) {
        self.base = base
    }

    @inline(__always) func step(_ offset: Int, of total: Int) throws { try base.step(offset, of: total) }
    @inline(__always) func checkpoint(_ index: Int) throws { try base.checkpoint(index) }
    @inline(__always) var countsTriplets: Bool { base.countsTriplets }
    @inline(__always) func reserve(_ row: inout [Side]) { base.reserve(&row) }
    func finish(pairs: SidePairTable.Rows) throws -> Int? { try base.finish(pairs: pairs) }
    func finish(count: Int) -> Int? { base.finish(count: count) }
    @inline(__always) func countFilter(_ event: FilterEvent) { counter.record(event) }
    @inline(__always) func countFilter(_ event: FilterEvent, times: Int) { counter.record(event, times: times) }
    var filterStatistics: BrickSearchFilterStatistics? { counter.statistics }
}

/// Zähler der Brute-Force-Filter eines Bereichs; gehört genau einem Worker.
final class FilterCounter {
    /// Bisher gezählte Filterschritte.
    private(set) var statistics = BrickSearchFilterStatistics()

    /// Zählt einen Schritt; nicht eingebettet, damit er im Profiler sichtbar bleibt.
    /// - Parameter event: Art des Schritts.
    @inline(never) func record(_ event: FilterEvent) {
        switch event {
        case .candidate: statistics.candidates += 1
        case .parityRejected: statistics.parityRejected += 1
        case .residueRejected: statistics.residueRejected += 1
        case .squareCheck: statistics.squareChecks += 1
        case .hit: statistics.hits += 1
        }
    }

    /// Zählt mehrere gleiche Schritte; getrennt von `record(_:)`, damit der Einzelschritt
    /// im Hotpath ein einziger Aufruf bleibt.
    /// - Parameters:
    ///   - event: Art des Schritts.
    ///   - times: Anzahl.
    @inline(never) func record(_ event: FilterEvent, times: Int) {
        switch event {
        case .candidate: statistics.candidates += times
        case .parityRejected: statistics.parityRejected += times
        case .residueRejected: statistics.residueRejected += times
        case .squareCheck: statistics.squareChecks += times
        case .hit: statistics.hits += times
        }
    }
}
