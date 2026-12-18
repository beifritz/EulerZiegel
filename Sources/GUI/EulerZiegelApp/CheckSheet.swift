import SwiftUI
import EulerZiegelCore

/// Prüft eine abgelegte Reihe mit einem wählbaren Verfahren (wie `--check`/`--recheck`).
struct CheckSheet: View {
    let series: SQLiteStore.Series
    @Bindable var viewModel: CheckViewModel
    let storage: StoreViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Reihe \(series.id) prüfen").font(.title2)
            Form {
                Section("Bestand") {
                    LabeledContent("Reihe", value: series.name)
                    LabeledContent("Kleinste Kante ab (c)", value: series.lowerEdge.formatted())
                    if let size = viewModel.storedSize {
                        LabeledContent("Bereichsgröße") {
                            if size.lowerBound == size.upperBound {
                                Text("\(size.lowerBound) Kanten")
                            } else {
                                Text("\(size.lowerBound) – \(size.upperBound) Kanten")
                            }
                        }
                    }
                    if let first = viewModel.storedRanges.first, let last = viewModel.storedRanges.last {
                        LabeledContent("Größte Kante (a)") {
                            Text("\(first.lowerBound) – \(last.upperBound) · \(series.ranges) Bereiche")
                        }
                    }
                }
                .textSelection(.enabled)
                SearchPathSection(search: $viewModel.profile.search)
                Section("Ausführung der Prüfung") {
                    ParallelismFields(run: $viewModel.profile.run, automaticTuning: $viewModel.automaticTuning, sizeLabel: "Paketgröße")
                    Toggle("Bestandene Bereiche erneut prüfen", isOn: $viewModel.recheck)
                }
                Section("Prüfauswahl nach Bereichsnummer") {
                    Toggle("Bereiche einschränken", isOn: Binding(
                        get: { !viewModel.within.isEmpty },
                        set: { viewModel.restrictRanges($0) }
                    ))
                    .disabled(viewModel.storedRanges.isEmpty)
                    if !viewModel.within.isEmpty {
                        EdgeRangeEditor(ranges: $viewModel.within, rangeSize: viewModel.profile.run.rangeSize,
                                        storedRanges: viewModel.storedRanges)
                    }
                }
            }
            .formStyle(.grouped)
            .disabled(viewModel.isRunning)
            planSummary
            status
            if !viewModel.mismatches.isEmpty || viewModel.checkedCount > 0 {
                CheckResultsTable(rows: viewModel.mismatches, selection: $viewModel.selection,
                                  isScanning: viewModel.isRunning)
            }
            HStack {
                Spacer()
                Button("Schließen") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .disabled(viewModel.isRunning)
                if !viewModel.isRunning {
                    Button("Prüfen") { viewModel.run(storage: storage) }
                        .keyboardShortcut(.defaultAction)
                        .disabled(viewModel.plan?.configuration == nil || storage.isSaving)
                }
            }
        }
        .padding()
        // Breit genug für die Aktivitätsanzeige; das Sheet folgt dem Inhalt und ist
        // in beiden Richtungen vergrößerbar.
        .frame(minWidth: 820, idealWidth: 900, maxWidth: .infinity,
               minHeight: 640, idealHeight: 860, maxHeight: .infinity)
        .presentationSizing(.fitted)
        .interactiveDismissDisabled(viewModel.isRunning)
        .onAppear { viewModel.prepare(series: series, storage: storage) }
        .onChange(of: viewModel.automaticTuning) { viewModel.prepare(series: series, storage: storage) }
        .onChange(of: viewModel.profile) { viewModel.prepare(series: series, storage: storage) }
        .onChange(of: viewModel.recheck) { viewModel.prepare(series: series, storage: storage) }
        .onChange(of: viewModel.within) { viewModel.prepare(series: series, storage: storage) }
    }

    /// Zeigt die verbleibenden Bestandsbereiche und die Zahl der Rechenpakete.
    @ViewBuilder private var planSummary: some View {
        if let plan = viewModel.plan {
            if plan.ranges.isEmpty {
                Text("Nichts zu prüfen")
            } else {
                let size = viewModel.profile.run.rangeSize
                let packages = plan.ranges.reduce(0) { $0 + ($1.count - 1) / max(1, size) + 1 }
                LabeledContent("Zu prüfen") {
                    Text("\(plan.ranges.count) Bereiche · \(packages) Pakete")
                }
            }
            if plan.isSelfCheck {
                Text("Selbstprüfung – Prüfverfahren entspricht der Reihe, keine unabhängige Prüfung")
                    .foregroundStyle(.secondary)
            }
        }
        if let message = viewModel.errorMessage {
            Text(message).foregroundStyle(.red)
        }
    }

    /// Arbeitsstand und Zähler; während des Laufs alle 0,2 s aus dem Core gelesen.
    private var status: some View {
        VStack(alignment: .leading, spacing: 4) {
            TimelineView(.animation(minimumInterval: 0.2, paused: !viewModel.isRunning)) { _ in
                let snapshot = currentSnapshot
                CoreActivityView(
                    snapshot: snapshot, path: viewModel.progressPath, isRunning: viewModel.isRunning,
                    elapsed: viewModel.isRunning ? viewModel.startedAt?.duration(to: .now) : viewModel.elapsed,
                    brickCount: viewModel.brickCount, tripletCount: viewModel.tripletCount,
                    filterStatistics: viewModel.filterStatistics, activeCount: viewModel.activeCount(snapshot),
                    checkProgress: viewModel.total > 0 ? (viewModel.checkedCount, viewModel.total) : nil,
                    onStop: { viewModel.stop() }
                )
            }
            HStack(spacing: 16) {
                Text("Übereinstimmend \(counted(viewModel.matchedCount.formatted()))")
                Text("Abweichend \(counted(viewModel.mismatches.count.formatted()))")
            }
            .monospacedDigit()
            if !viewModel.resultDescription.isEmpty {
                Text(viewModel.resultDescription).foregroundStyle(.secondary)
            }
        }
    }

    private var currentSnapshot: EulerCore.Progress.Snapshot? {
        viewModel.isRunning ? viewModel.progress?.snapshotIfAvailable() ?? viewModel.phaseProgress : viewModel.phaseProgress
    }

    /// Zähler erst nach einem Start; vorher „–“.
    private func counted(_ text: String) -> String {
        viewModel.isRunning || viewModel.elapsed != nil ? text : "–"
    }
}

#if DEBUG
#Preview("Prüf-Sheet mit Beispieldaten") {
    @Previewable @State var storage = StoreViewModel()
    @Previewable @State var check = CheckViewModel(profile: RunProfile())
    Group {
        if let series = storage.series.first {
            CheckSheet(series: series, viewModel: check, storage: storage)
        } else {
            Color.clear.frame(width: 820, height: 640)
        }
    }
    .previewStore(storage)
}
#endif
