import SwiftUI
import EulerZiegelCore

/// Prüft eine abgelegte Reihe mit einem wählbaren Verfahren (wie `--check`/`--recheck`).
struct CheckSheet: View {
    let series: BrickStoreSQLite.Series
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
        .frame(minWidth: 620, minHeight: 640)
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

    /// Fortschritt während des Laufs, danach Zähler und Dauer.
    private var status: some View {
        VStack(alignment: .leading, spacing: 4) {
            if viewModel.isRunning {
                TimelineView(.periodic(from: .now, by: 0.2)) { _ in
                    if let snapshot = viewModel.progress?.snapshotIfAvailable() {
                        ProgressView(value: snapshot.searchFraction) {
                            Text("Batches \(snapshot.completedRanges.formatted()) / \(snapshot.totalRanges.formatted())")
                        }
                    } else {
                        ProgressView(value: Double(viewModel.checkedCount), total: Double(max(viewModel.total, 1)))
                    }
                }
            }
            if viewModel.isRunning || viewModel.checkedCount > 0 || viewModel.elapsed != nil {
                Text("Geprüft \(viewModel.checkedCount.formatted()) / \(viewModel.total.formatted()) · übereinstimmend \(viewModel.matchedCount.formatted()) · abweichend \(viewModel.mismatches.count.formatted())")
                    .monospacedDigit()
            }
            if let elapsed = viewModel.elapsed {
                Text("Dauer \(elapsed.formatted(.units(allowed: [.minutes, .seconds, .milliseconds], width: .abbreviated)))")
                    .foregroundStyle(.secondary)
            }
            if !viewModel.resultDescription.isEmpty {
                Text(viewModel.resultDescription).foregroundStyle(.secondary)
            }
        }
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
