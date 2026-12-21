import SwiftUI
import EulerZiegelCore

/// Verbindet die drei Bereiche des Scanners mit dem gemeinsamen Prüfauftrag.
struct CheckPane: View {
    let pane: ScanPane
    let request: CheckRequest
    let storage: StoreViewModel
    let locked: Bool

    var body: some View {
        @Bindable var model = request.viewModel
        switch pane {
        case .profile:
            CheckForm(series: request.series, viewModel: model, storage: storage)
                .disabled(locked || storage.isLoading)
        case .core:
            ScrollView { CheckStatus(viewModel: model).padding(10) }
        case .bricks:
            if model.elapsed == nil && !model.isRunning {
                Text("Noch keine Prüfung gestartet").foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                CheckResultsTable(rows: model.mismatches, selection: $model.selection, isScanning: model.isRunning)
                    .padding(.top, 6)
            }
        }
    }
}

private struct CheckForm: View {
    let series: SQLiteStore.Series
    @Bindable var viewModel: CheckViewModel
    let storage: StoreViewModel

    var body: some View {
        SettingsGrid {
            Section("Bestand") {
                LabeledContent("Reihe", value: series.name)
                LabeledContent("Kleinste Kante ab (c)", value: series.lowerEdge.formatted())
                if let size = viewModel.storedSize {
                    LabeledContent("Paketgröße") {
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
                LabeledContent("Prüfstand") {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(series.checkedRanges) bestanden · \(series.mismatchedRanges) abweichend")
                        if series.ranges > 0 {
                            let share = Double(series.uncheckedRanges) / Double(series.ranges)
                            Text("\(series.uncheckedRanges) offen (\(share, format: .percent.precision(.fractionLength(0...2))))")
                        }
                    }
                }
                LabeledContent("Prüfungen") {
                    let counts = series.checksPerRange
                    if counts.lowerBound == counts.upperBound {
                        Text("\(series.checkCount) insgesamt · \(counts.lowerBound) je Bereich")
                    } else {
                        Text("\(series.checkCount) insgesamt · \(counts.lowerBound)–\(counts.upperBound) je Bereich")
                    }
                }
                .help("Alle gespeicherten Bereichsprüfungen einschließlich Wiederholungen und Abweichungen")
            }
            .textSelection(.enabled)
            SearchPathSection(search: $viewModel.profile.search)
            Section("Ausführung der Prüfung") {
                ParallelismFields(run: $viewModel.profile.run, automaticTuning: $viewModel.automaticTuning, sizeLabel: "Paketgröße")
                if viewModel.automaticTuning, let configuration = viewModel.plan?.configuration {
                    CalibrationFields(session: viewModel.calibration, configuration: configuration,
                                      profile: viewModel.profile)
                }
                Toggle("Bestandene Bereiche erneut prüfen", isOn: Binding(
                    get: { viewModel.recheck },
                    set: { viewModel.setRecheck($0, series: series, storage: storage) }
                ))
            }
            Section("Prüfauswahl nach Bereichsnummer") {
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Bereiche einschränken", isOn: Binding(
                        get: { !viewModel.within.isEmpty },
                        set: { viewModel.restrictRanges($0) }
                    ))
                    .disabled(viewModel.storedRanges.isEmpty)
                    if !viewModel.within.isEmpty {
                        EdgeRangeEditor(ranges: $viewModel.within, rangeSize: viewModel.profile.run.rangeSize,
                                        storedRanges: viewModel.storedRanges,
                                        candidates: viewModel.editorCandidates)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .onChange(of: viewModel.calibration.tuning) { viewModel.prepare(series: series, storage: storage) }
        .onChange(of: viewModel.automaticTuning) { viewModel.prepare(series: series, storage: storage) }
        .onChange(of: viewModel.profile) { viewModel.prepare(series: series, storage: storage) }
        .onChange(of: viewModel.within) { viewModel.prepare(series: series, storage: storage) }
    }
}

/// Bleibt auch bei eingeklappten Einstellungen neben dem Startknopf sichtbar.
struct CheckPlanSummary: View {
    let viewModel: CheckViewModel

    var body: some View {
        if let plan = viewModel.plan {
            if plan.ranges.isEmpty {
                Text("Nichts zu prüfen")
            } else {
                let size = viewModel.profile.run.rangeSize
                let packages = plan.ranges.reduce(0) { $0 + ($1.count - 1) / max(1, size) + 1 }
                Text("Zu prüfen: \(plan.ranges.count) Bereiche · \(packages) Pakete")
            }
            if plan.isSelfCheck {
                Text("Selbstprüfung – gleiches Verfahren wie die Reihe")
                    .foregroundStyle(.secondary)
            }
        }
        if let message = viewModel.errorMessage {
            Text(message).foregroundStyle(.red)
        }
    }
}

private struct CheckStatus: View {
    let viewModel: CheckViewModel

    /// Arbeitsstand und Zähler; während des Laufs alle 0,5 s aus dem Core gelesen, damit
    /// Paketbalken und Zähler bei kleinen Paketen ruhig bleiben.
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TimelineView(.animation(minimumInterval: 0.5, paused: !viewModel.isRunning)) { _ in
                let snapshot = currentSnapshot
                CoreActivityView(
                    snapshot: snapshot, path: viewModel.progressPath, targetSeconds: viewModel.analysisTarget, isRunning: viewModel.isRunning,
                    state: viewModel.control?.state,
                    brickCount: viewModel.brickCount, tripletCount: viewModel.tripletCount,
                    filterStatistics: viewModel.filterStatistics, activeCount: viewModel.activeCount(snapshot),
                    checkProgress: viewModel.total > 0 ? (viewModel.checkedCount, viewModel.total) : nil,
                    saving: viewModel.saveStatus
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
private struct CheckPreview: PreviewModifier {
    static func makeSharedContext() async throws -> StoreViewModel {
        let storage = StoreViewModel()
        await storage.loadPreviewData()
        storage.selectCheck(scan: ScanViewModel())
        if let request = storage.check {
            request.viewModel.setRecheck(true, series: request.series, storage: storage)
            request.viewModel.restrictRanges(true)
        }
        return storage
    }

    func body(content: Content, context: StoreViewModel) -> some View {
        content.environment(context)
    }
}

#Preview("Prüfmodus mit Beispieldaten", traits: .modifier(CheckPreview())) {
    @Previewable @Environment(StoreViewModel.self) var storage
    @Previewable @State var scan = ScanViewModel()
    @Previewable @State var layout = ScanPaneLayout()
    @Previewable @State var mode = ScanMode.check
    ScanView(viewModel: scan, storeViewModel: storage, mode: $mode, layout: $layout)
        .frame(width: 1180, height: 1020)
        .onAppear {
            if layout.isOpen(.bricks) { layout.toggle(.bricks) }
        }
}
#endif
