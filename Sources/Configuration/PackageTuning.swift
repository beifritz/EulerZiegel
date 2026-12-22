import EulerZiegelCore
import Foundation

/// Lokale Vorschläge für zusammenhängende Pakete. Keine dieser Daten gehört zum Profil.
struct PackageTuning: Sendable, Equatable {
    /// Jeder Prozess misst auf seinem Rechner und in seiner eigenen Build-Konfiguration.
    struct Key: Hashable, Sendable {
        let path: String
        let options: EulerCore.Options
        let minimum: Int
        let magnitude: Int
        /// Messwerte gelten nur für die Priorität, mit der gemessen wurde.
        let priority: EulerCore.Priority

        init(_ configuration: EulerCore.Configuration) {
            path = configuration.path.id
            options = configuration.options
            minimum = configuration.edges.lowerBound
            magnitude = PackageTuning.selectedUpper(configuration).leadingZeroBitCount
            priority = configuration.priority
        }
    }

    struct Measurement: Equatable, Sendable {
        let upperEdge: Int
        let edgesPerSecond: Double
    }

    /// Rundet positive Vorschläge auf 1, 2 oder 5 je Dekade ab, ohne Zeitlimits zu überschreiten.
    static func roundedSize(_ value: Int) -> Int {
        var unit = 1
        while unit <= value / 10 { unit *= 10 }
        switch value / unit {
        case 5...: return 5 * unit
        case 2...: return 2 * unit
        default: return unit
        }
    }

    static func selectedUpper(_ configuration: EulerCore.Configuration) -> Int {
        configuration.selection.last?.upperBound ?? configuration.edges.upperBound
    }

    var measurements: [Key: Measurement] = [:]
    var targets: [String: Int] = [:]

    func seconds(for configuration: EulerCore.Configuration) -> Int {
        seconds(for: configuration.path)
    }

    func seconds(for path: EulerCore.Path) -> Int {
        targets[path.id] ?? (path.algorithm == .bruteForce ? 10 : 30)
    }

    /// Die Paketzeit begrenzt die Größe zusätzlich zum Ziel von vier Paketen je Kern.
    ///
    /// Nach einer Messung gilt allein die Zielzeit, auch über `defaultRangeSize` hinaus: Der
    /// Speicher wächst kaum mit der Paketgröße (gemessen bis 10 Mio. Kanten je Paket).
    func limit(for configuration: EulerCore.Configuration) -> Int? {
        let bruteForce = configuration.algorithm == .bruteForce
        guard let sample = measurements[Key(configuration)] else {
            return bruteForce ? Self.bruteForceLimit(upperEdge: Self.selectedUpper(configuration)) : nil
        }
        let upper = Self.selectedUpper(configuration)
        let safety = bruteForce ? 0.75 * min(1, Double(sample.upperEdge) / Double(upper)) : 1
        let estimate = sample.edgesPerSecond * Double(seconds(for: configuration)) * safety
        return max(1, Int(estimate))
    }

    /// Konservativer Startwert ohne Messung. Die Anzahl möglicher Partner wächst mit a.
    static func bruteForceLimit(upperEdge: Int, debug: Bool = _isDebugAssertConfiguration()) -> Int {
        let partnerBudget = debug ? 1_000_000 : 100_000_000
        return max(1, min(10_000, partnerBudget / max(1, upperEdge)))
    }

    /// Stichproben am Ende gleich großer Abschnitte der ausgewählten Kanten.
    /// Kein Paket überquert eine Lücke, die höchste gewählte Kante ist immer dabei.
    static func sample(_ configuration: EulerCore.Configuration, processors: Int) throws -> EulerCore.Configuration {
        let total = configuration.selection.reduce(0) { $0 + $1.count }
        let workers = min(total, max(1, processors))
        let count = min(total, workers * 2)
        let upper = Self.selectedUpper(configuration)
        let limit = configuration.algorithm == .bruteForce
            ? max(1, bruteForceLimit(upperEdge: upper) / 8) : 10_000
        let size = min(limit, total / count)
        var ranges: [ClosedRange<Int>] = []
        var offset = 0
        var index = 0
        for part in 1...count {
            let position = part * total / count - 1
            while position >= offset + configuration.selection[index].count {
                offset += configuration.selection[index].count
                index += 1
            }
            let interval = configuration.selection[index]
            let end = interval.lowerBound + position - offset
            ranges.append(max(interval.lowerBound, end - size + 1)...end)
        }
        return try EulerCore.Configuration(from: configuration.edges.lowerBound, to: upper,
            algorithm: configuration.algorithm, mode: configuration.mode, options: configuration.options,
            workers: workers, rangeSize: size, priority: configuration.priority, selection: ranges)
    }
}

extension RunProfile {
    /// Auch leere manuelle Ausführungsfelder dürfen die Automatik nicht blockieren.
    mutating func suggestParallelism(processors: Int, tuning: PackageTuning = .init()) {
        var candidate = self
        candidate.run.workers = 1
        candidate.run.rangeSize = 1
        guard let configuration = try? candidate.configuration() else { return }
        run.suggestParallelism(processors: processors, limit: tuning.limit(for: configuration))
    }
}
