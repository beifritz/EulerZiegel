import Foundation

extension EulerCore {
    /// Abgeschlossene Bereiche größter Kanten einer Ergebnisablage.
    ///
    /// Vollständigkeit ergibt sich aus diesen Grenzen, nicht aus einem festen Raster
    /// oder einer Sortierreihenfolge der Ziegel.
    public struct Coverage: Sendable, Equatable {
        /// Abgeschlossene Bereiche, aufsteigend und überlappungsfrei; angrenzende bleiben getrennt.
        public private(set) var ranges: [ClosedRange<Edge>] = []

        /// Erstellt eine leere Abdeckung.
        public init() {}

        /// Erstellt eine Abdeckung aus abgeschlossenen Bereichen in beliebiger Reihenfolge.
        /// - Parameter ranges: Abgeschlossene Bereiche größter Kanten.
        /// - Throws: `EulerCore.StoreError.overlappingRange` bei Überlappung.
        public init(_ ranges: [ClosedRange<Edge>]) throws {
            for range in ranges { try insert(range) }
        }

        /// Fügt einen abgeschlossenen Bereich hinzu.
        /// - Parameter range: Bereich größter Kanten.
        /// - Throws: `EulerCore.StoreError.overlappingRange`, wenn er einen vorhandenen Bereich schneidet.
        public mutating func insert(_ range: ClosedRange<Edge>) throws {
            let index = ranges.firstIndex { $0.lowerBound > range.upperBound } ?? ranges.endIndex
            if index > ranges.startIndex, ranges[index - 1].upperBound >= range.lowerBound {
                throw EulerCore.StoreError.overlappingRange(range)
            }
            ranges.insert(range, at: index)
        }

        /// Fehlende Bereiche innerhalb globaler Grenzen.
        /// - Parameter edges: Globale Grenzen der größten Kante.
        /// - Returns: Lücken aufsteigend; leer, wenn `edges` vollständig abgedeckt ist.
        func missing(in edges: ClosedRange<Edge>) -> [ClosedRange<Edge>] {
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
}

extension EulerCore {
    /// Fehler einer Ergebnisablage.
    public enum StoreError: LocalizedError, Equatable, Sendable {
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
                "Die Datenbank gehört zu \(stored), angefragt ist \(requested); fortsetzbar nur bei gleichem Suchweg, gleichen Optionen und gleicher Untergrenze."
            case .overlappingRange(let range): "Bereich \(range.lowerBound)...\(range.upperBound) überschneidet einen gesicherten Bereich."
            case .unknownRun(let id): "Lauf \(id.uuidString) ist in der Datenbank nicht bekannt."
            case .inconsistent(let reason): "Datenbank widersprüchlich: \(reason)"
            }
        }
    }
}

extension EulerCore.Contract {
    /// Kennung der Ergebnisreihe: Suchweg, vollständige Optionen und Untergrenze, z. B.
    /// `euclid/side-pairs generator=mn ab 1`. Obergrenze und Core-Version gehören nicht dazu.
    public var series: String {
        let options = options.values.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        return "\(path) \(options.isEmpty ? "-" : options) ab \(lowerEdge)"
    }
}

extension EulerCore.Configuration {
    /// Dieselbe Suche, beschränkt auf die noch fehlenden Bereiche.
    /// - Parameter coverage: Bereits abgelegte Bereiche.
    /// - Returns: Konfiguration mit den Lücken als Auswahl; nil, wenn nichts fehlt.
    /// - Throws: `EulerCore.Error` wie beim Initializer (praktisch nicht zu erwarten).
    public func remaining(after coverage: EulerCore.Coverage) throws -> EulerCore.Configuration? {
        let missing = selection.flatMap { coverage.missing(in: $0) }
        guard !missing.isEmpty else { return nil }
        return try EulerCore.Configuration(from: edges.lowerBound, to: edges.upperBound, algorithm: algorithm, mode: mode,
                                            options: options, workers: workers, rangeSize: rangeSize, tick: tick,
                                            priority: priority, selection: missing)
    }
}

extension EulerCore {
    /// Ergebnis der Prüfung eines abgelegten Bereichs durch ein anderes Verfahren.
    ///
    /// Verglichen werden primitive Ziegel: `missing` fand der Prüfer, der Bestand nicht;
    /// `extra` steht im Bestand, der Prüfer fand ihn nicht.
    public struct Check: Sendable, Equatable {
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
        ///   - found: Primitive Ziegel des Prüfers.
        public init(edges: ClosedRange<Edge>, stored: [Brick], found: [Brick]) {
            let storedSet = Set(stored)
            let foundSet = Set(found)
            self.edges = edges
            self.stored = storedSet.count
            self.missing = foundSet.subtracting(storedSet).sorted()
            self.extra = storedSet.subtracting(foundSet).sorted()
        }
    }
}
