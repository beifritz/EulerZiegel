import EulerZiegelCore
import Foundation
import Observation

/// Sitzung aller Scannerfenster. Eine Probe liefert ausschließlich Laufzeiten.
@MainActor
@Observable
final class CalibrationSession {
    var tuning = PackageTuning()
    private(set) var task: Task<Void, Never>?
    private(set) var message: String?
    var isMeasuring: Bool { task != nil }

    /// Die Frist gilt einschließlich Vorbereitung. Nur vollständige Proben ersetzen alte Werte.
    func measure(_ configuration: EulerCore.Configuration, profile: RunProfile, timeoutAfter: Duration = .seconds(3)) {
        guard !isMeasuring else { return }
        message = nil
        let processors = ProcessInfo.processInfo.activeProcessorCount
        let options = profile.coreAddOns(forceCancellation: true)
        // Gemessen wird mit der Priorität des Laufs; Messwerte gelten je Priorität.
        let worker = Task.detached(priority: configuration.priority.taskPriority) {
            let sample = try PackageTuning.sample(configuration, processors: processors)
            let addOns = EulerCore.AddOns(enabled: true, cancellation: true,
                tripletCount: options.enabled && options.tripletCount,
                sidePairCapacity: options.enabled ? options.sidePairCapacity : 0,
                filterStatistics: options.enabled && options.filterStatistics)
            var slowest = Double.infinity
            try await EulerCore.forEachBatch(sample, addOns: addOns) { batch in
                let seconds = batch.elapsed.inSeconds
                if seconds > 0 { slowest = min(slowest, Double(batch.edges.count) / seconds) }
            }
            try Task.checkCancellation()
            return slowest
        }
        task = Task {
            let timeout = Task {
                do { try await Task.sleep(for: timeoutAfter) } catch { return }
                worker.cancel()
            }
            defer {
                timeout.cancel()
                task = nil
            }
            do {
                let rate = try await withTaskCancellationHandler {
                    try await worker.value
                } onCancel: {
                    worker.cancel()
                }
                try Task.checkCancellation()
                guard rate.isFinite, rate > 0 else {
                    message = String(localized: "Keine verwertbare Paketzeit.")
                    return
                }
                tuning.measurements[.init(configuration)] = .init(
                    upperEdge: PackageTuning.selectedUpper(configuration), edgesPerSecond: rate)
            } catch is CancellationError {
                message = Task.isCancelled ? String(localized: "Messung abgebrochen.")
                    : String(localized: "Messzeit überschritten. Kleinere Auswahl versuchen.")
            } catch {
                message = error.localizedDescription
            }
        }
    }

    func stop() { task?.cancel() }
}
