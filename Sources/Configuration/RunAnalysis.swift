import EulerZiegelCore
import Foundation

/// Beobachtung eines Laufs: Durchsatz, Restzeit und Vergleich der Paketzeiten mit der Prognose.
struct RunAnalysis: Sendable {
    let count: Int
    let totalRate: Double
    let workerRate: Double
    let meanSeconds: Double
    let remainingSeconds: Double?
    let lastPrediction: Double?
    let lastSeconds: Double
    let relativeError: Double?

    /// Erst nach der ersten Welle schätzen. Der Gesamtdurchsatz umfasst auch Wartezeiten.
    init?(_ snapshot: EulerCore.Progress.Snapshot) {
        let times = snapshot.packageTimes
        guard times.count > 0, times.seconds > 0,
              let duration = snapshot.searchDuration, duration > .zero else { return nil }
        count = times.count
        totalRate = Double(snapshot.completedEdges) / (duration / .seconds(1))
        workerRate = Double(times.edges) / times.seconds
        meanSeconds = times.seconds / Double(count)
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
