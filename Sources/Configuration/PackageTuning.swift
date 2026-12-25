import EulerZiegelCore
import Foundation

/// Regeln für die automatische Paketgröße (GUI-Automatik, CLI `--tune`). Keine dieser Daten gehört zum Profil.
enum PackageTuning {
    /// Rundet positive Vorschläge auf 1, 2 oder 5 je Dekade ab; abgerundet bleibt eine Obergrenze eingehalten.
    static func roundedSize(_ value: Int) -> Int {
        var unit = 1
        while unit <= value / 10 { unit *= 10 }
        switch value / unit {
        case 5...: return 5 * unit
        case 2...: return 2 * unit
        default: return unit
        }
    }

    /// Kerne, auf denen ein Lauf mit dieser Priorität rechnet: bei Hintergrund (`.background`)
    /// nur die Effizienzkerne, sonst alle aktiven Kerne.
    static func processors(for priority: EulerCore.Priority) -> Int {
        let all = ProcessInfo.processInfo.activeProcessorCount
        guard priority == .idle, sysctl("hw.nperflevels") == 2, let efficiency = sysctl("hw.perflevel1.logicalcpu"),
              efficiency > 0 else { return all }
        return min(efficiency, all)
    }

    private static func sysctl(_ name: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        return sysctlbyname(name, &value, &size, nil, 0) == 0 ? Int(value) : nil
    }

    /// Obergrenze der Paketgröße: Brute Force abhängig von der höchsten gewählten Kante, sonst keine.
    static func limit(for configuration: EulerCore.Configuration) -> Int? {
        guard configuration.algorithm == .bruteForce else { return nil }
        return bruteForceLimit(upperEdge: configuration.selection.last?.upperBound ?? configuration.edges.upperBound)
    }

    /// Konservative Grenze für Brute Force. Die Anzahl möglicher Partner wächst mit a.
    static func bruteForceLimit(upperEdge: Int, debug: Bool = _isDebugAssertConfiguration()) -> Int {
        let partnerBudget = debug ? 1_000_000 : 100_000_000
        return max(1, min(10_000, partnerBudget / max(1, upperEdge)))
    }
}

extension RunProfile {
    /// Auch leere manuelle Ausführungsfelder dürfen die Automatik nicht blockieren.
    mutating func suggestParallelism(processors: Int) {
        var candidate = self
        candidate.run.workers = 1
        candidate.run.rangeSize = 1
        guard let configuration = try? candidate.configuration() else { return }
        run.suggestParallelism(processors: processors, limit: PackageTuning.limit(for: configuration))
    }
}
