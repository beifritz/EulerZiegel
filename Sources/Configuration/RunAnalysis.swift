import EulerZiegelCore
import Foundation

/// Beobachtung eines Laufs. Alle Vorschläge gelten für eine Wiederholung derselben Auswahl.
struct RunAnalysis: Sendable {
    let count: Int
    let totalRate: Double
    let workerRate: Double
    let meanSeconds: Double
    let targetSeconds: Int
    let rangeSize: Int
    let suggestedSize: Int
    let remainingSeconds: Double?
    let lastPrediction: Double?
    let lastSeconds: Double
    let relativeError: Double?

    /// Erst nach der ersten Welle schätzen. Der Gesamtdurchsatz umfasst auch Wartezeiten.
    init?(_ snapshot: EulerCore.Progress.Snapshot, targetSeconds: Int) {
        let times = snapshot.packageTimes
        guard times.count > 0, times.seconds > 0, targetSeconds > 0,
              let duration = snapshot.searchDuration, duration > .zero else { return nil }
        count = times.count
        totalRate = Double(snapshot.completedEdges) / (duration / .seconds(1))
        workerRate = Double(times.edges) / times.seconds
        meanSeconds = times.seconds / Double(count)
        self.targetSeconds = targetSeconds
        rangeSize = snapshot.rangeSize
        // Vier Pakete je verfügbarer paralleler Aufgabe, höchstens bis zur nächsten Grenze.
        let balanced = (snapshot.totalEdges - 1) / (4 * snapshot.parallelism) + 1
        let limit = min(balanced, snapshot.longestRange)
        suggestedSize = max(1, Int(min(Double(limit), workerRate * Double(targetSeconds))))
        let left = snapshot.totalEdges - snapshot.completedEdges
        lastPrediction = times.lastPrediction
        lastSeconds = times.lastSeconds
        remainingSeconds = !snapshot.hasEnded && left > 0 && count >= snapshot.parallelism ? Double(left) / totalRate : nil
        relativeError = times.comparedSeconds > 0 ? times.absoluteError / times.comparedSeconds : nil
    }

    var rateText: String {
        totalRate.formatted(.number.precision(.significantDigits(1...4)))
    }

    private func timeText(_ seconds: Double) -> String {
        if seconds < 0.001 {
            return Duration.seconds(seconds).formatted(.units(allowed: [.microseconds], width: .narrow))
        }
        return Duration.seconds(seconds).formatted(RunDurationFormat.style)
    }

    var remainingText: String? {
        remainingSeconds.map { Duration.seconds($0).formatted(RunDurationFormat.style) }
    }

    /// Gemeinsame, regional formatierte Angaben für den Endblock und die GUI.
    var measurements: String {
        let rate = workerRate.formatted(.number.precision(.significantDigits(1...4)))
        let mean = timeText(meanSeconds)
        return String(localized: "Pakete: \(count.formatted()) · Ø \(mean) · \(rate) Kanten/s je Worker")
    }

    var recommendation: String {
        String(localized: "Paketgröße: \(rangeSize.formatted()) · Vorschlag für \(targetSeconds) s: \(suggestedSize.formatted())")
    }

    var lastComparison: String? {
        guard let lastPrediction else { return nil }
        let expected = timeText(lastPrediction)
        let actual = timeText(lastSeconds)
        return String(localized: "Letztes Paket: erwartet \(expected) · gemessen \(actual)")
    }

    var comparison: String? {
        guard let relativeError else { return nil }
        let value = relativeError.formatted(.percent.precision(.fractionLength(1)))
        return String(localized: "Prognosefehler: \(value) · Vergleiche: \((count - 1).formatted())")
    }
}
