import SwiftUI
import EulerZiegelCore

/// Verbindet die Bereiche des Scanners mit dem gemeinsamen Prüfauftrag.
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
        case .run:
            ScrollView { CheckStatus(viewModel: model).padding(10) }
        case .dimensions:
            // Im Prüfmodus nicht angezeigt (`ScanPane.panes(checking:filterStatistics:)`).
            EmptyView()
        case .filterStatistics:
            // `ScanView` zeigt `FilterStatisticsPane` in beiden Modi selbst.
            EmptyView()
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
            // Profildaten und Add-ons teilt der Prüflauf mit dem Scan desselben Fensters.
            ProfileDataSection(profile: $viewModel.profile, origin: String(localized: "Prüfen: Reihe \(series.id)"))
            Section("Bestand") {
                LabeledContent("Reihe", value: series.name)
                LabeledContent("Kleinste Kante ab (c)", value: series.lowerEdge.formatted())
                if let first = viewModel.storedRanges.first, let last = viewModel.storedRanges.last {
                    LabeledContent("Größte Kante (a)") {
                        Text("\(first.lowerBound) – \(last.upperBound) · \(series.ranges) Bereiche")
                    }
                }
                LabeledContent("Prüfstand") {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(series.checkedEdges) Kanten bestanden · \(series.mismatchedEdges) abweichend")
                        if series.edges > 0 {
                            let share = Double(series.uncheckedEdges) / Double(series.edges)
                            Text("\(series.uncheckedEdges) offen (\(share, format: .percent.precision(.fractionLength(0...2))))")
                        }
                    }
                }
                LabeledContent("Prüfungen") {
                    let counts = series.checksPerEdge
                    if counts.lowerBound == counts.upperBound {
                        Text("\(counts.lowerBound) je Kante · Prüfläufe: \(series.checkRuns)")
                    } else {
                        Text("\(counts.lowerBound)–\(counts.upperBound) je Kante · Prüfläufe: \(series.checkRuns)")
                    }
                }
                .help("Prüfungen je geprüfter Kante einschließlich Wiederholungen und Abweichungen; dazu die Zahl der Prüfläufe")
            }
            .textSelection(.enabled)
            SearchPathSection(search: $viewModel.profile.search)
            Section("Ausführung der Prüfung") {
                Toggle("Automatisch abstimmen", isOn: $viewModel.automaticTuning)
                TimeBudgetField(timeLimit: $viewModel.profile.run.timeLimit,
                                help: "Aktive Laufzeit, z. B. 90m, 8h oder 1h30m; danach endet die Prüfung wie mit Stop. Leer: ohne Budget.")
                Toggle("Bestandene Bereiche erneut prüfen", isOn: Binding(
                    get: { viewModel.recheck },
                    set: { viewModel.setRecheck($0, series: series, storage: storage) }
                ))
            }
            Section("Auswahl (größte Kante)") {
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Auswahl einschränken", isOn: Binding(
                        get: { !viewModel.within.isEmpty },
                        set: { viewModel.restrictRanges($0) }
                    ))
                    .disabled(viewModel.storedRanges.isEmpty)
                    if !viewModel.within.isEmpty {
                        EdgeRangeEditor(ranges: $viewModel.within)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            AdvancedSection(run: $viewModel.profile.run, automaticTuning: viewModel.automaticTuning,
                            addOns: $viewModel.profile.addOns, search: viewModel.profile.search)
        }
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
                Text("Zu prüfende Pakete: \(plan.packageCount)")
                    .help("\(plan.edgeCount) Kanten")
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

    /// Arbeitsstand, Zähler und offene Teilstücke; während des Laufs im Takt `DisplayCadence.activity` aus dem Core gelesen, damit
    /// Paketbalken und Zähler bei kleinen Paketen ruhig bleiben.
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TimelineView(.animation(minimumInterval: DisplayCadence.activity.inSeconds, paused: !viewModel.isRunning)) { _ in
                let snapshot = currentSnapshot
                RunActivityView(
                    snapshot: snapshot, settings: viewModel.runSettings, isRunning: viewModel.isRunning,
                    state: viewModel.control?.state,
                    outstandingChunks: viewModel.control?.outstandingChunks ?? 0,
                    brickCount: viewModel.brickCount, tripletCount: viewModel.tripletCount,
                    filterStatistics: viewModel.filterStatistics,
                    activeCount: viewModel.activeCount(snapshot),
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
        viewModel.displayedSnapshot()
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
    ScanView(viewModel: scan, storeViewModel: storage, mode: .check, layout: $layout)
        .frame(width: 1180, height: 1020)
        .onAppear {
            layout.show([.profile, .run])
        }
}
#endif
