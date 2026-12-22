import SwiftUI
import EulerZiegelCore
import UniformTypeIdentifiers

/// Suchoberfläche mit gemeinsamem JSON-Profil für CLI und GUI.
struct ScanView: View {
    @Bindable var viewModel: ScanViewModel
    let storeViewModel: StoreViewModel
    @State private var isImporting = false
    @State private var isExporting = false
    @State private var exportItem: ProfileExport?
    @Binding var mode: ScanMode
    @Binding var layout: ScanPaneLayout

    private var target: RunTarget { RunTarget(scan: viewModel, storage: storeViewModel, mode: mode) }
    private var request: CheckRequest? { target.request }
    private var locked: Bool { target.locked }
    private var running: Bool { target.running }

    private var modeSelection: Binding<ScanMode> {
        Binding(get: { running ? (request == nil ? .scan : .check) : mode }, set: { target in
            mode.select(target, scan: viewModel, storage: storeViewModel)
        })
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Group {
                    if let request {
                        Text("Reihe \(request.series.id) prüfen")
                    } else {
                        Text("Scan")
                    }
                }
                .font(.title)
                .fixedSize()
                #if Debug
                Text("Debug")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                #elseif Release
                Text("Release")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                #else
                Text("Unbekannte Konfiguration")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                #endif
                Spacer()
                if let request {
                    Menu {
                        ForEach(storeViewModel.checkableSeries) { series in
                            Button(series.name) { storeViewModel.selectCheck(series, scan: viewModel) }
                        }
                    } label: {
                        Text(request.series.name).lineLimit(1).truncationMode(.middle)
                    }
                    .frame(maxWidth: 360)
                    .disabled(locked || storeViewModel.isLoading)
                }
                Picker("Modus", selection: modeSelection) {
                    Text("Scan").tag(ScanMode.scan)
                    Text("Prüfen").tag(ScanMode.check)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize()
                .disabled(running || viewModel.calibration.isMeasuring || storeViewModel.isLoading || storeViewModel.checkableSeries.isEmpty)
            }

            GeometryReader { geometry in
                let height = geometry.size.height
                VStack(spacing: 0) {
                    ForEach(ScanPane.allCases, id: \.self) { pane in
                        paneHeader(pane)
                        paneContent(pane)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .frame(height: layout.height(of: pane, in: height))
                            .clipped()
                            .allowsHitTesting(layout.isOpen(pane))
                            .accessibilityHidden(!layout.isOpen(pane))
                        if pane != .bricks {
                            separator(after: pane, height: height)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }

            if viewModel.calibration.isMeasuring {
                HStack {
                    ProgressView().controlSize(.small)
                    Text("Kalibrierung läuft …")
                    Button("Stop") { viewModel.calibration.stop() }
                }
            } else if !running, let request {
                CheckPlanSummary(viewModel: request.viewModel)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
        .frame(minWidth: 480, minHeight: 560)
        .onChange(of: viewModel.profile.run.ranges) { viewModel.updateParallelism() }
        .onChange(of: viewModel.profile.search.minEdge) { viewModel.updateParallelism() }
        .onChange(of: viewModel.profile.search) { viewModel.updateParallelism() }
        .onChange(of: viewModel.calibration.tuning, initial: true) { viewModel.updateParallelism() }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                if !locked { viewModel.loadProfile(from: url) }
            case .failure(let error): viewModel.errorMessage = error.localizedDescription
            }
        }
        .fileExporter(
            isPresented: $isExporting,
            item: exportItem,
            contentTypes: [.json],
            defaultFilename: "profil.json"
        ) { result in
            if case .failure(let error) = result {
                viewModel.errorMessage = error.localizedDescription
            }
        }
        .alert("Fehler beim Scan oder bei der Profilverwaltung", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func paneHeader(_ pane: ScanPane) -> some View {
        HStack {
            Button {
                layout.toggle(pane)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: layout.isOpen(pane) ? "chevron.down" : "chevron.right")
                        .frame(width: 14)
                    Text(pane.title(checking: request != nil)).font(.headline)
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(layout.isOpen(pane) ? Text("Ausgeklappt") : Text("Eingeklappt"))
            if pane == .core && !viewModel.calibration.isMeasuring {
                let target = target
                let check = request?.viewModel
                TimelineView(.animation(minimumInterval: 0.1, paused: !running)) { _ in
                    RunControls(
                        checking: check != nil, state: target.state,
                        elapsed: check == nil ? (running || !viewModel.resultDescription.isEmpty ? viewModel.elapsed : nil)
                            : check?.displayedElapsed,
                        canStart: target.canStart,
                        start: target.start, pause: target.pause, resume: target.resume, stop: target.stop
                    )
                }
                .layoutPriority(1)
            }
            if request == nil && pane == .profile && layout.isOpen(pane) {
                profileActions
            }
        }
        .padding(.horizontal, 10)
        .frame(height: ScanPaneLayout.headerHeight)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 7))
    }

    private var profileActions: some View {
        HStack {
            Button("Profil laden…") { isImporting = true }
            Button("Profil speichern…") {
                do {
                    exportItem = ProfileExport(data: try RunProfileStore.encode(viewModel.makeProfile()))
                    isExporting = true
                } catch {
                    viewModel.errorMessage = error.localizedDescription
                }
            }
        }
        .disabled(locked)
    }

    @ViewBuilder
    private func paneContent(_ pane: ScanPane) -> some View {
        if let request {
            CheckPane(pane: pane, request: request, storage: storeViewModel, locked: locked)
                .id(request.series.id)
        } else {
            scanContent(pane)
        }
    }

    @ViewBuilder
    private func scanContent(_ pane: ScanPane) -> some View {
        switch pane {
        case .profile:
            ProfileEditor(viewModel: viewModel, storeURL: storeViewModel.storeURL)
                .disabled(locked)
        case .core:
            ScrollView {
                ScanStatus(viewModel: viewModel, storage: storeViewModel)
                    .padding(10)
            }
        case .bricks:
            HStack(alignment: .top, spacing: 12) {
                BrickResultsTable(
                    rows: viewModel.rows,
                    selectedBrick: $viewModel.selectedBrick,
                    sortOrder: $viewModel.sortOrder,
                    isScanning: viewModel.isScanning,
                    minimumTableHeight: 60
                )
                if let brick = viewModel.selectedBrick {
                    BrickDetails(row: BrickRow(brick: brick))
                        .frame(maxWidth: 350)
                }
            }
            .padding(.top, 6)
        }
    }

    @ViewBuilder
    private func separator(after pane: ScanPane, height: CGFloat) -> some View {
        if let next = layout.neighbor(after: pane) {
            ScanDivider { delta in
                layout.resize(pane, next, by: delta, in: height)
            }
        } else {
            Color.clear.frame(height: ScanPaneLayout.separatorHeight)
        }
    }

}

/// Laufsteuerung neben der separaten Schaltfläche zum Aufklappen des Cockpits.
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
    /// Sperrt Eingaben, solange ein Scan, eine Messung oder das Speichern läuft.
    var locked: Bool { scan.isScanning || storage.isSaving || scan.calibration.isMeasuring }
    var running: Bool { request?.viewModel.isRunning ?? scan.isScanning }
    var canStart: Bool {
        !locked && !storage.isLoading && (mode != .check || request?.viewModel.plan?.configuration != nil)
    }
    /// Zustand der Pausensteuerung; nil ohne laufende Arbeit.
    var state: EulerCore.RunControl.State? { running ? control?.state ?? .ended : nil }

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

private struct RunControls: View {
    let checking: Bool
    let state: EulerCore.RunControl.State?
    let elapsed: Duration?
    let canStart: Bool
    let start: () -> Void
    let pause: () -> Void
    let resume: () -> Void
    let stop: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            if state == .requested { Text("Pause angefordert").foregroundStyle(.secondary) }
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

enum ScanPane: CaseIterable {
    case profile, core, bricks

    func title(checking: Bool) -> LocalizedStringKey {
        switch self {
        case .profile: checking ? "Bestand und Prüfung" : "Profil"
        case .core: "Core"
        case .bricks: checking ? "Abweichungen" : "Ziegelliste"
        }
    }

    var minimum: CGFloat {
        switch self {
        case .profile, .core: 80
        case .bricks: 120
        }
    }
}

/// Verteilt die freie Höhe nach Anteilen. Eingeklappte Bereiche behalten ihren Anteil
/// für das nächste Öffnen, während die übrigen den frei gewordenen Platz nutzen.
struct ScanPaneLayout {
    static let headerHeight: CGFloat = 34
    static let separatorHeight: CGFloat = 12
    private var collapsed: Set<ScanPane> = []
    private var weights: [ScanPane: CGFloat] = [.profile: 0.46, .core: 0.22, .bricks: 0.32]

    func isOpen(_ pane: ScanPane) -> Bool { !collapsed.contains(pane) }

    mutating func toggle(_ pane: ScanPane) {
        collapsed.formSymmetricDifference([pane])
    }

    func neighbor(after pane: ScanPane) -> ScanPane? {
        guard isOpen(pane) else { return nil }
        return ScanPane.allCases.drop(while: { $0 != pane }).dropFirst().first(where: isOpen)
    }

    private func scale(in height: CGFloat) -> CGFloat {
        let open = ScanPane.allCases.filter(isOpen)
        let available = height - 3 * Self.headerHeight - 2 * Self.separatorHeight
        let extra = available - open.reduce(0) { $0 + $1.minimum }
        let total = open.reduce(0) { $0 + weights[$1, default: 0] }
        return total > 0 ? max(0, extra) / total : 0
    }

    func height(of pane: ScanPane, in height: CGFloat) -> CGFloat {
        guard isOpen(pane) else { return 0 }
        return pane.minimum + weights[pane, default: 0] * scale(in: height)
    }

    /// Verschiebt ausschließlich die Grenze zwischen zwei offenen Bereichen.
    mutating func resize(_ upper: ScanPane, _ lower: ScanPane, by delta: CGFloat, in height: CGFloat) {
        let factor = scale(in: height)
        guard factor > 0 else { return }
        let amount = min(weights[lower, default: 0] - 0.001, max(0.001 - weights[upper, default: 0], delta / factor))
        weights[upper, default: 0] += amount
        weights[lower, default: 0] -= amount
    }
}

/// Relative Mausbewegung im Fenster, unabhängig vom wandernden Trenner.
private struct ScanDivider: View {
    let move: (CGFloat) -> Void
    @State private var previous: CGFloat = 0
    @State private var hovering = false

    var body: some View {
        ZStack {
            Divider()
            Capsule()
                .fill(hovering ? Color.accentColor : Color.secondary)
                .frame(width: 42, height: 4)
        }
        .frame(height: ScanPaneLayout.separatorHeight)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
            .onChanged { value in
                move(value.translation.height - previous)
                previous = value.translation.height
            }
            .onEnded { _ in previous = 0 })
        .help("Ziehen, um die Bereichshöhe zu ändern")
        .accessibilityElement()
        .accessibilityLabel("Bereichshöhe")
        .accessibilityAdjustableAction { direction in
            move(direction == .increment ? 24 : -24)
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

/// Hinweis „nicht gesichert“ mit Sichern und Verwerfen für einen Scan ohne Ablage.
private struct UnsavedNotice: View {
    let viewModel: ScanViewModel
    let storage: StoreViewModel

    var body: some View {
        HStack(spacing: 8) {
            Label("Nicht gesichert", systemImage: "exclamationmark.circle")
                .foregroundStyle(.orange)
            Text("\(viewModel.held?.edgeCount ?? 0) Kanten · \(viewModel.brickCount) Ziegel")
                .foregroundStyle(.secondary)
            Spacer()
            if storage.store == nil {
                Text("Zum Sichern Datenbank öffnen…")
                    .foregroundStyle(.secondary)
            } else {
                Button("Sichern") { Task { await viewModel.save(to: storage) } }
                    .disabled(storage.isLoading || storage.isSaving)
            }
            Button("Erweitern") { viewModel.extend() }
                .disabled(storage.isSaving)
                .help("Rechnet die noch fehlenden Bereiche der aktuellen Auswahl im selben Lauf")
            Button("Verwerfen", role: .destructive) { viewModel.discardUnsavedResults() }
                .disabled(storage.isSaving)
        }
        .font(.caption)
    }
}

/// Begrenzt laufende Statusaktualisierungen auf diesen Ansichtsbereich.
private struct ScanStatus: View {
    @Bindable var viewModel: ScanViewModel
    let storage: StoreViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if viewModel.hasUnsavedResults && !viewModel.isScanning {
                UnsavedNotice(viewModel: viewModel, storage: storage)
            }
            CoreActivityView(
                snapshot: viewModel.phaseProgress, path: viewModel.progressPath, targetSeconds: viewModel.analysisTarget,
                isRunning: viewModel.isScanning,
                state: viewModel.control?.state,
                brickCount: viewModel.isScanning ? viewModel.receivedBrickCount : viewModel.brickCount,
                tripletCount: viewModel.tripletCount, filterStatistics: viewModel.filterStatistics,
                activeCount: viewModel.activePackageCount, saving: viewModel.saveStatus
            )
            if !viewModel.resultDescription.isEmpty {
                Text(viewModel.resultDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Übergibt bereits validierte JSON-Daten an den systemeigenen Speicherdialog.
private struct ProfileExport: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { item in item.data }
    }
}

#Preview {
    @Previewable @State var layout = ScanPaneLayout()
    @Previewable @State var model = ScanViewModel()
    ScanView(viewModel: model, storeViewModel: StoreViewModel(), mode: .constant(.scan), layout: $layout)
        .frame(width: 1420, height: 1120)
        .onAppear {
            model.automaticTuning = true
            if layout.isOpen(.bricks) { layout.toggle(.bricks) }
        }
}

#Preview("Ergebnisse und Details") {
    @Previewable @State var layout = ScanPaneLayout()
    let model = ScanViewModel(batchSearch: { profile, deliver in
        let bricks = [Brick(a: 240, b: 117, c: 44), Brick(a: 480, b: 234, c: 88)].compactMap { $0 }
        await deliver(profile.run.span, bricks, nil, nil)
    })
    ScanView(viewModel: model, storeViewModel: StoreViewModel(), mode: .constant(.scan), layout: $layout)
        .frame(width: 760, height: 620)
        .task {
            model.scan()
            await model.scanTask?.value
            model.selectedBrick = model.rows.first?.brick
        }
}


#Preview("Laufsteuerung") {
    VStack(alignment: .trailing) {
        ForEach([nil, .running, .requested, .paused] as [EulerCore.RunControl.State?], id: \.self) { state in
            RunControls(checking: false, state: state, elapsed: .seconds(42), canStart: true,
                        start: {}, pause: {}, resume: {}, stop: {})
        }
        RunControls(checking: true, state: nil, elapsed: nil, canStart: true,
                    start: {}, pause: {}, resume: {}, stop: {})
    }
    .padding()
}
