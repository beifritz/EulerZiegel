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
            Text(series.name).foregroundStyle(.secondary).textSelection(.enabled)
            Text("Bestand · kleinste Kante ab \(series.lowerEdge) · \(series.ranges) Bereiche · größte Kante \(series.upperEdge?.formatted() ?? "–")")
                .textSelection(.enabled)
            Form {
                SearchPathSection(search: $viewModel.profile.search)
                Section("Lauf") {
                    Toggle("Automatisch abstimmen", isOn: $viewModel.automaticTuning)
                    TextField("Workerzahl", value: $viewModel.profile.run.workers, format: .number)
                        .disabled(viewModel.automaticTuning)
                    TextField("Bereichsgröße", value: $viewModel.profile.run.rangeSize, format: .number)
                        .disabled(viewModel.automaticTuning)
                    Toggle("Bestandene Bereiche erneut prüfen", isOn: $viewModel.recheck)
                    TextField("Bereiche einschränken (leer = alle)", value: $viewModel.within,
                              format: OptionalEdgeRangeListFormat(), prompt: Text("1-1000000"))
                }
                .disabled(viewModel.isRunning)
                Section {
                    planSummary
                }
            }
            .formStyle(.grouped)
            .disabled(viewModel.isRunning)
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

    /// Vorschau des Laufs: zu prüfende und übersprungene Bereiche, Selbstprüfung.
    @ViewBuilder private var planSummary: some View {
        if let plan = viewModel.plan {
            if plan.ranges.isEmpty {
                Text("Nichts zu prüfen")
            } else {
                LabeledContent("Zu prüfen", value: "\(plan.ranges.count.formatted()) Bereiche")
            }
            if !plan.partiallyCovered.isEmpty {
                Text("\(plan.partiallyCovered.count.formatted()) Bereiche nur teilweise in der Auswahl – übersprungen")
                    .foregroundStyle(.orange)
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
                    filterStatistics: viewModel.filterStatistics, activeCount: snapshot?.activeRanges.count ?? 0,
                    onStop: { viewModel.stop() }
                )
            }
            HStack(spacing: 16) {
                Text("Geprüft \(counted("\(viewModel.checkedCount.formatted()) / \(viewModel.total.formatted())"))")
                Text("Übereinstimmend \(counted(viewModel.matchedCount.formatted()))")
                Text("Abweichend \(counted(viewModel.mismatches.count.formatted()))")
                Text("Übersprungen \((viewModel.plan?.partiallyCovered.count ?? 0).formatted())")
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

/// Bereichsliste wie `RunProfile.EdgeRangeListFormat`, ein leeres Feld bedeutet keine Einschränkung.
private struct OptionalEdgeRangeListFormat: ParseableFormatStyle {
    var parseStrategy: Strategy { Strategy() }

    func format(_ value: [RunProfile.EdgeRange]) -> String {
        value.isEmpty ? "" : RunProfile.EdgeRangeListFormat().format(value)
    }

    struct Strategy: ParseStrategy {
        func parse(_ value: String) throws -> [RunProfile.EdgeRange] {
            value.trimmingCharacters(in: .whitespaces).isEmpty ? [] : try RunProfile.EdgeRange.list(value)
        }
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
