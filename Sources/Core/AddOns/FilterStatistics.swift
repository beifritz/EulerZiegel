extension AddOns {
    /// Ergänzt beliebige Hooks um die Filterstatistik (Suchwege mit `CountsFilterSteps`).
    ///
    /// Als eigener Typ statt Laufzeitschalter: Schon eine nicht genommene
    /// Verzweigung je Kandidat verlangsamte die innerste Schleife messbar
    /// (BF/SidePairs 1…20.000 um etwa 50 %). Suchwege mit `CountsFilterSteps` wählen diese Variante nur
    /// bei eingeschalteter Statistik.
    struct FilterCountingHooks<Base: SearchHooks>: SearchHooks {
        /// Hooks für alle übrigen Add-ons.
        let base: Base
        /// Zähler des Bereichs.
        private let counter = AddOns.FilterCounter()

        /// Erstellt die Hooks mit leerer Statistik.
        /// - Parameter base: Hooks für alle übrigen Add-ons.
        init(_ base: Base) {
            self.base = base
        }

        @inline(__always) func step(_ offset: Int, of total: Int) throws { try base.step(offset, of: total) }
        @inline(__always) func partner(_ offset: Int, of span: Int) throws { try base.partner(offset, of: span) }
        @inline(__always) func checkpoint(_ index: Int) throws { try base.checkpoint(index) }
        @inline(__always) var countsTriplets: Bool { base.countsTriplets }
        @inline(__always) func reserve(_ row: inout [Side]) { base.reserve(&row) }
        func finish(count: Int) -> Int? { base.finish(count: count) }
        @inline(__always) func countFilter(_ event: FilterEvent) { counter.record(event) }
        @inline(__always) func countFilter(_ event: FilterEvent, times: Int) { counter.record(event, times: times) }
        @inline(__always) func countCombinations(_ cause: CombinationCause, _ count: Int) { counter.record(cause, count) }
        var filterStatistics: EulerCore.FilterStatistics { counter.statistics }
        @inline(__always) var countsFilterSteps: Bool { true }
    }
}

extension AddOns {
    /// Zähler der Filterstatistik eines Bereichs; gehört genau einem Worker.
    ///
    /// Die Zähler liegen in einem Feld, indiziert mit `FilterEvent.rawValue`: Ein `switch` je
    /// Schritt wird ab vielen Fällen zur indirekten Sprungtabelle, deren Ziel bei wechselnden
    /// Ereignissen schlecht vorhergesagt wird (BF/SidePairs mit Statistik etwa 20 % langsamer).
    final class FilterCounter {
        /// Zählerfeld, ein Eintrag je `FilterEvent`.
        private let counts: UnsafeMutablePointer<Int>
        /// Verworfene Kantenkombinationen, ein Eintrag je `CombinationCause`.
        private let combinations: UnsafeMutablePointer<Double>

        /// Erstellt leere Zähler.
        init() {
            counts = .allocate(capacity: FilterEvent.allCases.count)
            counts.initialize(repeating: 0, count: FilterEvent.allCases.count)
            combinations = .allocate(capacity: CombinationCause.allCases.count)
            combinations.initialize(repeating: 0, count: CombinationCause.allCases.count)
        }

        deinit {
            counts.deallocate()
            combinations.deallocate()
        }

        /// Zählt einen Schritt; nicht eingebettet, damit er im Profiler sichtbar bleibt.
        /// - Parameter event: Art des Schritts.
        @inline(never) func record(_ event: FilterEvent) {
            counts[event.rawValue] += 1
        }

        /// Zählt mehrere gleiche Schritte; getrennt von `record(_:)`, damit der Einzelschritt
        /// im Hotpath ein einziger Aufruf bleibt.
        /// - Parameters:
        ///   - event: Art des Schritts.
        ///   - times: Anzahl.
        @inline(never) func record(_ event: FilterEvent, times: Int) {
            counts[event.rawValue] += times
        }

        /// Zählt verworfene Kantenkombinationen der gewichteten Filterstatistik.
        /// - Parameters:
        ///   - cause: Filterschritt.
        ///   - count: Anzahl der Kombinationen.
        @inline(never) func record(_ cause: CombinationCause, _ count: Int) {
            combinations[cause.rawValue] += Double(count)
        }

        /// Bisher gezählte Filterschritte.
        var statistics: EulerCore.FilterStatistics {
            var statistics = EulerCore.FilterStatistics()
            for event in FilterEvent.allCases {
                let count = counts[event.rawValue]
                switch event {
                case .candidate: statistics.candidates = count
                case .lowerBoundRejected: statistics.lowerBoundRejected = count
                case .parityRejected: statistics.parityRejected = count
                case .residueRejected: statistics.residueRejected = count
                case .squareCheck: statistics.squareChecks = count
                case .hit: statistics.hits = count
                case .scale: statistics.scales = count
                case .unusableScale: statistics.unusableScales = count
                case .mask: statistics.masks = count
                case .rejectedMask: statistics.rejectedMasks = count
                case .partner: statistics.partners = count
                case .largerPartner: statistics.largerPartners = count
                case .rejectedPartner: statistics.rejectedPartners = count
                case .pairCheck: statistics.pairChecks = count
                case .pairHit: statistics.pairHits = count
                case .primitiveSkippedEdge: statistics.primitiveSkippedEdges = count
                case .primitiveSkippedPair: statistics.primitiveSkippedPairs = count
                case .primitiveSavedPairCheck: statistics.primitiveSavedPairChecks = count
                case .nonPrimitiveHit: statistics.nonPrimitiveHits = count
                }
            }
            for cause in CombinationCause.allCases {
                let count = combinations[cause.rawValue]
                switch cause {
                case .lowerBound: statistics.lowerBoundCombinations = count
                case .parity: statistics.parityCombinations = count
                case .residue: statistics.residueCombinations = count
                case .square: statistics.squareCombinations = count
                case .primitive: statistics.primitiveCombinations = count
                }
            }
            return statistics
        }
    }
}
