import SwiftUI
import EulerZiegelCore

/// Laufzustand und Laufaktionen eines Fensters für Kopfzeile und Menü „Lauf“.
///
/// Ein laufender Prüflauf hat Vorrang vor dem gewählten Modus, damit jedes Fenster
/// dieselbe Arbeit steuert.
@MainActor
struct RunTarget {
    let scan: ScanViewModel
    let storage: StoreViewModel
    let mode: ScanMode

    /// Angezeigte Prüfung; nil im Scanmodus.
    var request: CheckRequest? {
        if scan.isScanning { return nil }
        return mode == .check || storage.check?.viewModel.isRunning == true ? storage.check : nil
    }
    /// Sperrt Eingaben, solange ein Scan oder das Speichern läuft.
    var locked: Bool { scan.isScanning || storage.isSaving }
    var running: Bool { request?.viewModel.isRunning ?? scan.isScanning }
    var canStart: Bool {
        !locked && !storage.isLoading && (mode != .check || request?.viewModel.plan?.configuration != nil)
    }
    /// Zustand der Pausensteuerung; nil ohne laufende Arbeit.
    var state: EulerCore.RunControl.State? { running ? control?.state ?? .ended : nil }
    /// Vergebene, noch nicht gelieferte Teilstücke, auf die eine angeforderte Pause wartet.
    var outstandingChunks: Int { control?.outstandingChunks ?? 0 }

    private var control: EulerCore.RunControl? {
        if let check = request?.viewModel { return check.control }
        return scan.control
    }

    /// Startet den Lauf; ein neuer Scan fragt vorher, ob ungesicherte Ergebnisse verworfen werden.
    func start() {
        if request == nil, scan.hasUnsavedResults, !UnsavedResults.confirmDiscard() { return }
        mode.start(scan: scan, storage: storage)
    }

    /// „Sichern“ ist möglich, wenn ein ungesicherter Scan vorliegt und eine Ablage frei ist.
    var canSave: Bool {
        scan.hasUnsavedResults && !scan.isScanning && storage.store != nil && !storage.isLoading && !storage.isSaving
    }

    func save() { Task { await scan.save(to: storage) } }
    func pause() { control?.pause() }
    func resume() { control?.resume() }

    /// Pausiert einen laufenden Lauf, sonst setzt sie ihn fort. Der Zustand wird beim
    /// Aufruf gelesen, weil `RunControl` nicht beobachtbar ist.
    func togglePause() {
        if control?.state == .running { pause() } else { resume() }
    }

    func stop() {
        if let check = request?.viewModel { check.stop() } else { scan.stop() }
    }
}

/// Laufsteuerung in der Kopfzeile „Core“; Laufzeit und offene Teilstücke werden nur während
/// eines Laufs fortgeschrieben, weil `RunControl` nicht beobachtbar ist.
struct RunHeaderControls: View {
    let target: RunTarget

    var body: some View {
        let scan = target.scan
        let check = target.request?.viewModel
        TimelineView(.animation(minimumInterval: DisplayCadence.intake.inSeconds, paused: !target.running)) { _ in
            RunControls(
                checking: check != nil, state: target.state, outstandingChunks: target.outstandingChunks,
                elapsed: check == nil ? (target.running || scan.runSettings != nil ? scan.elapsed : nil)
                    : check?.displayedElapsed,
                canStart: target.canStart,
                start: target.start, pause: target.pause, resume: target.resume, stop: target.stop
            )
        }
    }
}

private struct RunControls: View {
    let checking: Bool
    let state: EulerCore.RunControl.State?
    /// Offene Teilstücke; nur bei angeforderter Pause angezeigt.
    var outstandingChunks = 0
    let elapsed: Duration?
    let canStart: Bool
    let start: () -> Void
    let pause: () -> Void
    let resume: () -> Void
    let stop: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            if state == .requested {
                Text("Pause angefordert – \(Text(outstandingChunks: outstandingChunks))")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            if state == .paused { Text("Pausiert").foregroundStyle(.secondary) }
            if let elapsed {
                Text(elapsed.formatted(RunDurationFormat.style)).monospacedDigit()
            }
            ViewThatFits(in: .horizontal) {
                actions.fixedSize()
                actions.labelStyle(.iconOnly).fixedSize()
            }
        }
        .controlSize(.small)
    }

    private var actions: some View {
        HStack(spacing: 6) {
            if let state {
                if state == .running {
                    Button("Pause", systemImage: "pause.fill", action: pause).help("Pause")
                } else if state != .ended {
                    Button("Fortsetzen", systemImage: "play.fill", action: resume).help("Fortsetzen")
                }
                Button("Stop", systemImage: "stop.fill", action: stop).help("Stop")
                    .disabled(state == .ended)
            } else {
                Button(checking ? "Prüfen" : "Scan", systemImage: "play.fill", action: start)
                    .buttonStyle(.borderedProminent)
                    .help(checking ? Text("Prüfen") : Text("Scan"))
                    .disabled(!canStart)
            }
        }
    }
}

/// Rückfragen zu ungesicherten Ergebnissen eines Scans ohne Ablage.
@MainActor
enum UnsavedResults {
    /// Fragt, ob ungesicherte Ergebnisse für einen neuen Scan verworfen werden dürfen.
    /// - Returns: true, wenn verworfen werden darf.
    static func confirmDiscard() -> Bool {
        let alert = NSAlert()
        alert.messageText = String(localized: "Ungesicherte Ergebnisse verwerfen?")
        alert.informativeText = String(localized: "Der neue Scan ersetzt die Ergebnisse des letzten Scans. Sichern ist mit ⌘S möglich.")
        alert.addButton(withTitle: String(localized: "Verwerfen und starten"))
        alert.addButton(withTitle: String(localized: "Abbrechen"))
        return alert.runModal() == .alertFirstButtonReturn
    }
}

#Preview("Laufsteuerung") {
    VStack(alignment: .trailing) {
        ForEach([nil, .running, .requested, .paused] as [EulerCore.RunControl.State?], id: \.self) { state in
            RunControls(checking: false, state: state, outstandingChunks: 2, elapsed: .seconds(42), canStart: true,
                        start: {}, pause: {}, resume: {}, stop: {})
        }
        RunControls(checking: false, state: .requested, outstandingChunks: 1, elapsed: .seconds(42), canStart: true,
                    start: {}, pause: {}, resume: {}, stop: {})
        RunControls(checking: true, state: nil, elapsed: nil, canStart: true,
                    start: {}, pause: {}, resume: {}, stop: {})
    }
    .padding()
}
