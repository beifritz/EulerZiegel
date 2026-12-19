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

    private var request: CheckRequest? {
        if viewModel.isScanning { return nil }
        return mode == .check || storeViewModel.check?.viewModel.isRunning == true ? storeViewModel.check : nil
    }
    private var locked: Bool { viewModel.isScanning || storeViewModel.isSaving || viewModel.calibration.isMeasuring }
    private var running: Bool { request?.viewModel.isRunning ?? viewModel.isScanning }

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
        .onChange(of: viewModel.profile.run.minEdge) { viewModel.updateParallelism() }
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
                let check = request?.viewModel
                let control = check == nil ? viewModel.control : check?.control
                TimelineView(.animation(minimumInterval: 0.1, paused: !running)) { _ in
                    RunControls(
                        checking: check != nil, state: running ? control?.state ?? .ended : nil,
                        elapsed: check == nil ? (running || !viewModel.resultDescription.isEmpty ? viewModel.elapsed : nil)
                            : check?.displayedElapsed,
                        canStart: !locked && !storeViewModel.isLoading &&
                            (mode != .check || check?.plan?.configuration != nil),
                        start: { mode.start(scan: viewModel, storage: storeViewModel) },
                        pause: { control?.pause() }, resume: { control?.resume() },
                        stop: { if let check { check.stop() } else { viewModel.stop() } }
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
                ScanStatus(viewModel: viewModel)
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

/// Begrenzt laufende Statusaktualisierungen auf diesen Ansichtsbereich.
private struct ScanStatus: View {
    @Bindable var viewModel: ScanViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            CoreActivityView(
                snapshot: viewModel.phaseProgress, path: viewModel.progressPath, targetSeconds: viewModel.analysisTarget,
                isRunning: viewModel.isScanning,
                paused: viewModel.control?.state == .paused,
                brickCount: viewModel.isScanning ? viewModel.receivedBrickCount : viewModel.brickCount,
                tripletCount: viewModel.tripletCount, filterStatistics: viewModel.filterStatistics,
                activeCount: viewModel.activePackageCount
            )
            if !viewModel.resultDescription.isEmpty {
                Text(viewModel.resultDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Suchweg und Optionen; gemeinsam für Scan und Prüfverfahren.
struct SearchPathSection: View {
    @Binding var search: RunProfile.Search

    var body: some View {
        Section("Suchweg") {
            Picker("Algorithmus", selection: $search.algorithm) {
                ForEach(EulerCore.Algorithm.allCases, id: \.self) { algorithm in
                    Text(algorithm.title).tag(algorithm)
                }
            }
            // Ausführungsarten ohne Suchweg für das gewählte Verfahren sind gesperrt.
            Picker("Ausführung", selection: $search.mode) {
                ForEach(EulerCore.Mode.allCases, id: \.self) { mode in
                    Text(mode.title).tag(mode)
                        .disabled(EulerCore.Path.find(algorithm: search.algorithm, mode: mode) == nil)
                }
            }
            .pickerStyle(.segmented)
            // Optionen kommen aus dem Core; jede Achse wird ein eigener Picker.
            ForEach(search.path?.options ?? []) { axis in
                Picker(axis.key, selection: optionBinding(axis)) {
                    ForEach(axis.values, id: \.self) { value in
                        Text(value).tag(value)
                    }
                }
                .help(axis.summary)
            }
        }
        // Optionen gelten je Suchweg; beim Wechsel gelten wieder die Standards.
        // Ein neues Verfahren startet mit seinem bevorzugten Weg.
        .onChange(of: search.algorithm) { _, algorithm in
            search.options = [:]
            search.mode = algorithm.preferredMode
        }
        .onChange(of: search.mode) { search.options = [:] }
    }

    private func optionBinding(_ axis: EulerCore.OptionAxis) -> Binding<String> {
        Binding(
            get: { search.options[axis.key] ?? axis.defaultValue },
            set: { search.options[axis.key] = $0 == axis.defaultValue ? nil : $0 }
        )
    }
}

/// Ausführungsparameter für freie Scans und Bestandsprüfungen.
struct ParallelismFields: View {
    @Binding var run: RunProfile.Run
    @Binding var automaticTuning: Bool
    var sizeLabel: LocalizedStringKey = "Bereichsgröße"

    var body: some View {
        Toggle("Automatisch abstimmen", isOn: $automaticTuning)
        LabeledContent("Workerzahl") {
            TextField("Workerzahl", value: $run.workers, format: .number)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 160)
        }
        .disabled(automaticTuning)
        LabeledContent(sizeLabel) {
            TextField(sizeLabel, value: $run.rangeSize, format: .number)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 160)
        }
        .disabled(automaticTuning)
    }
}

/// Die Zielzeit verändert nur den Vorschlag. Gemessen wird ausschließlich per Knopfdruck.
struct CalibrationFields: View {
    let session: CalibrationSession
    let configuration: EulerCore.Configuration
    let profile: RunProfile

    var body: some View {
        let sample = session.tuning.measurements[.init(configuration)]
        let target = Binding<Double>(
            get: { Double(session.tuning.seconds(for: configuration)) },
            set: { session.tuning.targets[configuration.path.id] = Int($0.rounded()) }
        )
        LabeledContent("Zielzeit je Paket") {
            HStack {
                Slider(value: target, in: 10...60, step: 5) {
                    Text("Zielzeit je Paket")
                }
                .labelsHidden()
                .accessibilityValue("\(Int(target.wrappedValue)) Sekunden")
                .frame(maxWidth: 220)
                Text("\(Int(target.wrappedValue)) s")
                    .monospacedDigit()
                    .fixedSize()
                    .accessibilityHidden(true)
            }
        }
        .help("Richtwert nach der Messung. Kurze Pakete halten mehrere Worker beschäftigt.")
        LabeledContent("Kalibrierung") {
            HStack {
                Text(sample == nil ? "Nicht vorhanden" : "Vorhanden")
                    .foregroundStyle(.secondary)
                Button(sample == nil ? "Jetzt messen" : "Neu messen") {
                    session.measure(configuration, profile: profile)
                }
            }
        }
        if let sample {
            LabeledContent("Gemessen bis") { Text(sample.upperEdge, format: .number) }
            LabeledContent("Je Worker") {
                Text("\(sample.edgesPerSecond, format: .number.precision(.significantDigits(1...3))) Kanten/s")
            }
            .help("Durchsatz des langsamsten Probepakets ohne Vorbereitung")
        }
        if let message = session.message {
            Text(message).foregroundStyle(.secondary)
        }
    }
}

/// Gemeinsame, breitenabhängige Anordnung der Scan- und Prüfeinstellungen.
struct SettingsGrid<Content: View>: View {
    @ViewBuilder let sections: () -> Content

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 540), spacing: 12, alignment: .top)], spacing: 12) {
                ForEach(sections: sections()) { section in
                    GroupBox {
                        Form { section.content }
                            .formStyle(.columns)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(6)
                    } label: {
                        section.header
                    }
                }
            }
            .padding(10)
        }
        .textFieldStyle(.roundedBorder)
    }
}

/// Editierbare Sucheinstellungen ohne Datei- oder Suchlogik.
private struct ProfileEditor: View {
    @Bindable var viewModel: ScanViewModel

    let storeURL: URL?

    /// Beschreibung des gewählten Suchwegs; nil bei nicht existierender Kombination.
    private var path: EulerCore.Path? { viewModel.profile.search.path }

    private var pathName: String {
        CapabilityText.pathName(viewModel.profile.search.algorithm, viewModel.profile.search.mode)
    }

    var body: some View {
        SettingsGrid { sections }
    }

    private var sections: some View {
        Group {
            Section("Profildaten") {
                LabeledContent("Profilname") {
                    TextField("Profilname", text: $viewModel.profile.name).labelsHidden()
                }
                LabeledContent("Notiz") {
                    TextField("Notiz", text: $viewModel.profile.note, axis: .vertical)
                        .labelsHidden()
                        .lineLimit(2...5)
                }
            }
            SearchPathSection(search: $viewModel.profile.search)
            Section("Lauf") {
                HStack {
                    Toggle("In Datenbank ablegen", isOn: $viewModel.storesResults)
                        .disabled(storeURL == nil)
                    if let storeURL {
                        Text(storeURL.lastPathComponent).help(storeURL.path)
                    } else {
                        Text("Keine Datenbank geöffnet").foregroundStyle(.secondary)
                    }
                }
                LabeledContent("Kleinste Kante ab (c)") {
                    TextField("Kleinste Kante ab (c)", value: $viewModel.profile.run.minEdge, format: .number)
                        .labelsHidden()
                        .multilineTextAlignment(.trailing)
                        .frame(width: 160)
                }
                .help("Gilt für alle Bereiche. Eine andere Untergrenze bildet eine eigene Ergebnisreihe.")
                if let first = viewModel.profile.run.ranges.first,
                   viewModel.profile.run.minEdge < 1 || viewModel.profile.run.minEdge > first.start {
                    Text("Die kleinste Kante muss mindestens 1 sein und darf den ersten Bereichsstart nicht überschreiten.")
                        .foregroundStyle(.secondary)
                }
                ParallelismFields(run: $viewModel.profile.run, automaticTuning: $viewModel.automaticTuning)
                if viewModel.automaticTuning, let configuration = try? viewModel.profile.configuration() {
                    CalibrationFields(session: viewModel.calibration, configuration: configuration,
                                      profile: viewModel.profile)
                }
                HStack {
                    if let count = viewModel.profile.run.batchCount(size: viewModel.profile.run.rangeSize),
                       viewModel.profile.run.workers > 0 {
                        Text("Pakete: \(count) · Parallel bis zu \(min(count, viewModel.profile.run.workers))")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Section("Bereiche (größte Kante)") {
                EdgeRangeEditor(ranges: $viewModel.profile.run.ranges, rangeSize: viewModel.profile.run.rangeSize)
            }
            Section("Add-ons allgemein") {
                Toggle("Add-ons", isOn: $viewModel.profile.addOns.enabled)
                ForEach(AddOnCatalog.general.filter(\.showsInGUI), id: \.addOn) { descriptor in
                    addOnControl(descriptor)
                        .disabled(!viewModel.profile.addOns.enabled)
                }
            }
            Section("Add-ons des Suchwegs") {
                ForEach(AddOnCatalog.path.filter(\.showsInGUI), id: \.addOn) { descriptor in
                    pathAddOn(descriptor.addOn, isOn: descriptor.isActive(in: viewModel.profile.addOns)) {
                        addOnControl(descriptor)
                    }
                }
            }
        }
    }

    /// Bedienelement eines Add-ons aus dem Katalog: Schalter oder Zahlenfeld.
    @ViewBuilder
    private func addOnControl(_ descriptor: AddOnDescriptor) -> some View {
        switch descriptor.kind {
        case .toggle(let keyPath):
            Toggle(descriptor.guiLabel, isOn: $viewModel.profile.addOns[dynamicMember: keyPath])
        case .count(let keyPath):
            LabeledContent(descriptor.guiLabel) {
                TextField(descriptor.guiLabel, value: $viewModel.profile.addOns[dynamicMember: keyPath], format: .number)
                    .labelsHidden()
            }
        }
    }

    /// Wegabhängiges Add-on: nicht unterstützt und aus → deaktiviert; eingeschaltet → Wert bleibt mit Hinweis.
    @ViewBuilder
    private func pathAddOn<Content: View>(_ addOn: EulerCore.AddOn, isOn: Bool, @ViewBuilder control: () -> Content) -> some View {
        let supported = path?.addOns.contains(addOn) ?? false
        VStack(alignment: .leading, spacing: 2) {
            control()
                .disabled(!viewModel.profile.addOns.enabled || (!supported && !isOn))
            if !supported && isOn && viewModel.profile.addOns.enabled {
                Text("wirkungslos bei \(pathName)")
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
