import Foundation

extension EulerCore {
    /// Gemeinsamer, nebenläufig lesbarer Arbeitsstand eines Suchlaufs.
    public final class Progress: @unchecked Sendable {
        /// Laufzeiten vollständig übernommener Pakete in der Reihenfolge ihrer Fertigstellung.
        public struct PackageTimes: Sendable {
            /// Zahl der Pakete mit messbarer Dauer.
            public private(set) var count = 0
            /// Kanten in den gemessenen Paketen.
            public private(set) var edges = 0
            /// Summe der Paketzeiten, auch wenn sie sich zeitlich überschneiden.
            public private(set) var seconds = 0.0
            /// Zuletzt gemessene Paketzeit in Sekunden.
            public private(set) var lastSeconds = 0.0

            /// Nimmt die Dauer eines übernommenen Pakets auf.
            mutating func record(edges size: Int, elapsed: Duration) {
                guard elapsed > .zero, size > 0 else { return }
                let actual = elapsed / .seconds(1)
                count += 1
                edges += size
                lastSeconds = actual
                seconds += actual
            }
        }

        /// Momentaufnahme der getrennten Arbeitsstände.
        public struct Snapshot: Sendable {
            /// Die globale Vorbereitung ist noch nicht abgeschlossen.
            public let isPreparing: Bool
            /// Gleichgewichteter Arbeitsstand der Suche über alle Bereiche.
            public let searchFraction: Double
            /// Anzahl vollständig abgeschlossener Bereiche.
            public let completedRanges: Int
            /// Untergrenzen der aktuell bearbeiteten Bereiche.
            public var activeRanges: Set<Edge> { Set(activeFractions.keys) }
            /// Paketfortschritt nach Untergrenze, einschließlich gerade gestarteter Pakete.
            public let activeFractions: [Edge: Double]
            /// Laufzeit ab dem ersten Signal bis höchstens zur ersten vollständigen Meldung,
            /// ohne bestätigte Pausen.
            public let activeDurations: [Edge: Duration]
            /// Ausführungszeiten ohne Vorbereitung und Wartezeit auf die Übernahme.
            public let packageTimes: PackageTimes
            /// Nach Abschluss oder Abbruch wird keine Restzeit mehr geschätzt.
            public let hasEnded: Bool
            /// Anzahl gewählter Kanten ohne Lücken.
            public let totalEdges: Int
            /// Länge des längsten zusammenhängenden Auswahlbereichs.
            public let longestRange: Int
            /// Eingestellte Paketgröße vor dem Kürzen an Bereichsgrenzen.
            public let rangeSize: Int
            /// Anzahl der Kanten in vollständig abgeschlossenen Paketen.
            public let completedEdges: Int
            /// Maximale Anzahl gleichzeitig bearbeitbarer Pakete dieses Laufs.
            public let parallelism: Int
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
        private let parallelism: Int
        private let totalEdges: Int
        private let longestRange: Int
        private let rangeSize: Int
        private let configuration: EulerCore.Configuration
        private var packageTimes = PackageTimes()
        private var preparing = true
        private var completed = 0
        private var completedEdges = 0
        /// Bezugspunkt der Laufuhr `activeTime`.
        private let origin = ContinuousClock.now
        /// Stand der Laufuhr beim ersten Signal je Paket.
        private var packageStarts: [Edge: Duration] = [:]
        // Zwischen 100 % und der Übernahme durch die TaskGroup kann Wartezeit liegen.
        private var finishedDurations: [Edge: Duration] = [:]
        private var searchByRange: [Edge: Double] = [:]
        private var control: RunControl?
        private var startedAt: ContinuousClock.Instant?
        private var preparedAt: ContinuousClock.Instant?
        private var endedAt: ContinuousClock.Instant?

        /// Erstellt einen Fortschrittsstand für eine geprüfte Konfiguration.
        /// - Parameter configuration: Bereichsauswahl und Bereichsgröße.
        public init(configuration: EulerCore.Configuration) {
            totalEdges = configuration.selection.reduce(0) { $0 + $1.count }
            longestRange = configuration.selection.lazy.map(\.count).max() ?? 0
            rangeSize = configuration.rangeSize
            totalRanges = configuration.workRangeCount
            parallelism = min(configuration.workers, configuration.workRangeCount)
            self.configuration = configuration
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
            var durations: [Edge: Duration] = [:]
            if endedAt == nil {
                let now = activeTime(at: end)
                durations = packageStarts.mapValues { now - $0 }
                for (edge, duration) in finishedDurations { durations[edge] = duration }
            }
            // Erst beim Lesen summieren. Abgeschlossene Pakete zählen als ganze Einheiten.
            let searchTotal = Double(completed) + searchByRange.values.reduce(0, +)
            return Snapshot(isPreparing: preparing, searchFraction: min(1, searchTotal / Double(totalRanges)),
                            completedRanges: completed, activeFractions: endedAt == nil ? searchByRange : [:],
                            activeDurations: durations,
                            packageTimes: packageTimes, hasEnded: endedAt != nil, totalEdges: totalEdges,
                            longestRange: longestRange, rangeSize: rangeSize,
                            completedEdges: completedEdges, parallelism: parallelism,
                            totalRanges: totalRanges,
                            elapsed: control?.elapsed(since: start, until: end) ?? start.duration(to: end), preparationDuration: start.duration(to: preparationEnd),
                            searchDuration: preparedAt.map { control?.elapsed(since: $0, until: end) ?? $0.duration(to: end) })
        }

        /// Laufuhr seit `origin` ohne bestätigte Pausen; Pakete, die im Liefertakt über
        /// eine Pause reichen, zählen so nur ihre aktive Zeit. Unter der Sperre aufrufen.
        private func activeTime(at instant: ContinuousClock.Instant = .now) -> Duration {
            control?.elapsed(since: origin, until: instant) ?? origin.duration(to: instant)
        }

        func started(control: RunControl? = nil) {
            lock.lock()
            self.control = control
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

        /// Meldet den Anteil eines Bereichs. Ein Teilbereich im Liefertakt zählt als Anteil
        /// seines Pakets; liegt der Bereich nicht ganz in einem Paket, gilt er selbst als Paket.
        /// - Parameters:
        ///   - range: Gemeldeter Bereich, ein Paket oder ein Teil davon.
        ///   - fraction: Bearbeiteter Anteil des Bereichs zwischen 0 und 1.
        func update(range: ClosedRange<Edge>, fraction: Double) {
            var package = range
            var value = min(1, max(0, fraction))
            if let found = configuration.package(containing: range.lowerBound), found != range,
               found.contains(range.upperBound) {
                package = found
                value = (Double(range.lowerBound - found.lowerBound) + value * Double(range.count)) / Double(found.count)
            }
            lock.lock()
            defer { lock.unlock() }
            let key = package.lowerBound
            let previous = searchByRange[key]
            if previous == nil { packageStarts[key] = activeTime() }
            if value > (previous ?? -1) {
                searchByRange[key] = value
                if value == 1, let start = packageStarts.removeValue(forKey: key) {
                    finishedDurations[key] = activeTime() - start
                }
            }
        }

        func finished(range: ClosedRange<Edge>, elapsed: Duration = .zero) {
            lock.lock()
            packageTimes.record(edges: range.count, elapsed: elapsed)
            completed += 1
            completedEdges += range.count
            finishedDurations.removeValue(forKey: range.lowerBound)
            packageStarts.removeValue(forKey: range.lowerBound)
            searchByRange.removeValue(forKey: range.lowerBound)
            lock.unlock()
        }
    }
}

extension EulerCore {
    /// Ergebnis eines abgeschlossenen, disjunkten Suchbereichs.
    public struct Batch: Sendable {
        /// Bereich der bearbeiteten größten Kanten.
        public let edges: ClosedRange<Edge>
        /// In diesem Bereich gefundene primitive Ziegel ohne garantierte Reihenfolge.
        public let bricks: [Brick]
        /// Zugeordnete Tripelanzahl: Seitenpaare ohne Kathete `≡ 2 (mod 4)`, die in einem
        /// primitiven Ziegel vorkommen können; nil bei abgeschalteter oder nicht verfügbarer Zählung.
        public let tripletCount: Int?
        /// Zählwerte der Brute-Force-Filter; nil bei abgeschalteter Statistik oder anderen Suchwegen.
        public let filterStatistics: EulerCore.FilterStatistics?
        /// Suchvertrag des Laufs; gleich für alle Batches eines Laufs.
        public let contract: EulerCore.Contract
        /// Rechenzeit dieses Bereichs im Worker; ohne Wartezeit auf einen freien Worker
        /// und ohne Verarbeitung beim Empfänger (z. B. Ablage oder Ausgabe).
        public let elapsed: Duration

        init(edges: ClosedRange<Edge>, bricks: [Brick], tripletCount: Int?, filterStatistics: EulerCore.FilterStatistics? = nil,
             contract: EulerCore.Contract, elapsed: Duration) {
            self.edges = edges
            self.bricks = bricks
            self.tripletCount = tripletCount
            self.filterStatistics = filterStatistics
            self.contract = contract
            self.elapsed = elapsed
        }

        /// Vereinigt diesen Batch mit dem direkt anschließenden desselben Laufs, z. B. die
        /// Teilstücke eines Pakets vor dem Ablegen. Ziegel, Zähler und Rechenzeit werden summiert.
        /// - Parameter next: Batch, dessen Bereich direkt nach `edges` beginnt.
        /// - Returns: Batch über beide Bereiche.
        /// - Precondition: Gleicher Vertrag, lückenlos anschließend, dieselben aktiven Zähler.
        public func joined(with next: Self) -> Self {
            precondition(contract == next.contract && edges.upperBound + 1 == next.edges.lowerBound)
            precondition((tripletCount == nil) == (next.tripletCount == nil))
            precondition((filterStatistics == nil) == (next.filterStatistics == nil))
            return Self(edges: edges.lowerBound...next.edges.upperBound, bricks: bricks + next.bricks,
                        tripletCount: tripletCount.map { $0 + (next.tripletCount ?? 0) },
                        filterStatistics: filterStatistics.map { $0 + (next.filterStatistics ?? .init()) },
                        contract: contract, elapsed: elapsed + next.elapsed)
        }
    }
}

extension EulerCore {
    /// Beobachtete Arbeit eines Suchwegs in einem Bereich (Add-on `filterStatistics`).
    ///
    /// Die Statistik verändert weder Filter noch Ergebnisse. Jeder Suchweg füllt nur seine Gruppe.
    ///
    /// **Brute Force:** `candidates == lowerBoundRejected + parityRejected + residueRejected + squareChecks`; bei
    /// SidePairs ist `hits − primitiveSkippedPairs` die Tripelzahl. Die Direktsuche überspringt Paritätsfälle per
    /// Schrittweite und zählt die übersprungenen Paare als Kandidat und Paritätsablehnung.
    ///
    /// **Gauß:** `scales` ist die Teilerzahl aller Kanten `a ≢ 2 (mod 4)`,
    /// `partners − primitiveSkippedPairs` die Tripelzahl,
    /// `pairChecks` die Prüfungen der dritten Flächendiagonale (`n(n−1)/2` je Kante mit `n`
    /// Partnern) und `pairHits` die Ziegelzahl. Euklid und Brute Force side-pairs zählen
    /// `pairChecks` und `pairHits` über die gemeinsame Seitenpaartabelle.
    ///
    /// **Primitiv:** Die Suche meldet nur primitive Ziegel. Schnellpfade zählen übersprungene
    /// Kanten und Paare sowie die durch die Paritätsaufteilung gesparten Paarprüfungen;
    /// verworfene Treffer mit ggT > 1 zählen alle Suchwege mit Statistik, auch die mit
    /// gefilterter voller Suche.
    public struct FilterStatistics: Sendable, Equatable {
        /// Betrachtete Kantenpaare.
        public var candidates = 0
        /// Zwischen Profilminimum und dynamischer Unterkante übersprungene Paare.
        public var lowerBoundRejected = 0
        /// Vom Paritätsfilter verworfene Paare.
        public var parityRejected = 0
        /// Vom Residuenfilter verworfene Paare.
        public var residueRejected = 0
        /// Exakte Quadratprüfungen.
        public var squareChecks = 0
        /// Ganzzahlige Flächendiagonalen.
        public var hits = 0

        /// Gauß: durchlaufene Skalierungen `k | a`.
        public var scales = 0
        /// Gauß: Skalierungen ohne Erzeuger (`a/k = 1` oder `a/k` gerade, aber nicht durch 4 teilbar).
        public var unusableScales = 0
        /// Gauß: geprüfte Aufteilungen der primitiven Kathete in `m` und `n`.
        public var masks = 0
        /// Gauß: verworfene Aufteilungen (Komplement bereits besucht oder doppelt).
        public var rejectedMasks = 0
        /// Gauß: übergebene Partner (Seitenpaare).
        public var partners = 0
        /// Gauß: erzeugte Gegenkatheten `b > a`; dort ist `a` die kleinere Kathete.
        public var largerPartners = 0
        /// Gauß: erzeugte Partner unter der Untergrenze (`b < minimum`).
        public var rejectedPartners = 0
        /// Gauß und SidePairs: Prüfungen der dritten Flächendiagonale.
        public var pairChecks = 0
        /// Gauß und SidePairs: erfolgreiche Prüfungen, d. h. gemeldete Ziegel.
        public var pairHits = 0

        /// Primitiv: übersprungene größte Kanten `a ≡ 2 (mod 4)`.
        public var primitiveSkippedEdges = 0
        /// Primitiv: nicht eingetragene Seitenpaare mit einer Kathete `≡ 2 (mod 4)`.
        public var primitiveSkippedPairs = 0
        /// Primitiv: durch die Paritätsaufteilung gesparte Paarprüfungen, d. h. `n(n−1)/2` je
        /// Kante abzüglich der tatsächlichen Prüfungen ungerade × gerade.
        public var primitiveSavedPairChecks = 0
        /// Primitiv: verworfene Treffer mit gemeinsamem Teiler (ggT > 1).
        public var nonPrimitiveHits = 0

        /// Gewichtet: von der Unterkante (dynamisch oder `minEdge`) verworfene Kantenkombinationen.
        ///
        /// Die gewichteten Felder zählen Kombinationen a > b > c statt Schritte; jede Kombination
        /// bei dem ersten Filterschritt, der sie ausschließt. Als `Double`, weil die Summen
        /// über viele große Kanten `Int` überschreiten können.
        public var lowerBoundCombinations: Double = 0
        /// Gewichtet: vom Paritätsfilter verworfene Kantenkombinationen.
        public var parityCombinations: Double = 0
        /// Gewichtet: vom Residuenfilter verworfene Kantenkombinationen.
        public var residueCombinations: Double = 0
        /// Gewichtet: durch eine gescheiterte Quadratprüfung verworfene Kantenkombinationen.
        public var squareCombinations: Double = 0
        /// Gewichtet: mit einer Kathete `≡ 2 (mod 4)` übersprungene Kantenkombinationen.
        public var primitiveCombinations: Double = 0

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
            sum.lowerBoundRejected += rhs.lowerBoundRejected
            sum.parityRejected += rhs.parityRejected
            sum.residueRejected += rhs.residueRejected
            sum.squareChecks += rhs.squareChecks
            sum.hits += rhs.hits
            sum.scales += rhs.scales
            sum.unusableScales += rhs.unusableScales
            sum.masks += rhs.masks
            sum.rejectedMasks += rhs.rejectedMasks
            sum.partners += rhs.partners
            sum.largerPartners += rhs.largerPartners
            sum.rejectedPartners += rhs.rejectedPartners
            sum.pairChecks += rhs.pairChecks
            sum.pairHits += rhs.pairHits
            sum.primitiveSkippedEdges += rhs.primitiveSkippedEdges
            sum.primitiveSkippedPairs += rhs.primitiveSkippedPairs
            sum.primitiveSavedPairChecks += rhs.primitiveSavedPairChecks
            sum.nonPrimitiveHits += rhs.nonPrimitiveHits
            sum.lowerBoundCombinations += rhs.lowerBoundCombinations
            sum.parityCombinations += rhs.parityCombinations
            sum.residueCombinations += rhs.residueCombinations
            sum.squareCombinations += rhs.squareCombinations
            sum.primitiveCombinations += rhs.primitiveCombinations
            return sum
        }
    }
}
