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
            Form {
                SearchPathSection(search: $viewModel.profile.search)
                Section("Lauf") {
                    TextField("Workerzahl", value: $viewModel.profile.run.workers, format: .number)
                    TextField("Bereichsgröße", value: $viewModel.profile.run.rangeSize, format: .number)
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
                if viewModel.isRunning {
                    Button("Stop") { viewModel.stop() }
                } else {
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
            TimelineView(.animation(minimumInterval: 0.2, paused: !viewModel.isRunning)) { context in
                RunActivityView(snapshot: currentSnapshot, path: viewModel.progressPath,
                                isRunning: viewModel.isRunning, elapsed: currentElapsed(at: context.date)) {
                    RunActivityRow(label: "Geprüft", value: counted("\(viewModel.checkedCount.formatted()) / \(viewModel.total.formatted())"))
                    RunActivityRow(label: "übereinstimmend", value: counted(viewModel.matchedCount.formatted()))
                    RunActivityRow(label: "abweichend", value: counted(viewModel.mismatches.count.formatted()))
                    RunActivityRow(label: "übersprungen", value: (viewModel.plan?.partiallyCovered.count ?? 0).formatted())
                }
            }
            if !viewModel.resultDescription.isEmpty {
                Text(viewModel.resultDescription).foregroundStyle(.secondary)
            }
        }
    }

    private var currentSnapshot: EulerCore.Progress.Snapshot? {
        viewModel.isRunning ? viewModel.progress?.snapshotIfAvailable() ?? viewModel.phaseProgress : viewModel.phaseProgress
    }

    /// Laufzeit: während des Laufs aus dem Core-Stand, danach die gemessene Wanduhrdauer.
    private func currentElapsed(at date: Date) -> Duration? {
        viewModel.isRunning ? currentSnapshot?.elapsed : viewModel.elapsed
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

#Preview("Prüf-Sheet mit Beispieldaten") {
    @Previewable @State var storage = StoreViewModel()
    @Previewable @State var check = CheckViewModel(profile: RunProfile())
    Group {
        if let series = storage.series.first {
            CheckSheet(series: series, viewModel: check, storage: storage)
        } else {
            ProgressView("Beispieldaten werden angelegt …").frame(width: 820, height: 640)
        }
    }
    .task { await storage.loadPreviewData() }
}
