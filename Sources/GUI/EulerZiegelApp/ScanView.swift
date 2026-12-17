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

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("EulerZiegel")
                    .font(.title)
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
            }

            ProfileEditor(viewModel: viewModel, storeURL: storeViewModel.storeURL, series: storeViewModel.series)
                .disabled(viewModel.isScanning)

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
            .disabled(viewModel.isScanning)

            Divider()
            ScanStatus(viewModel: viewModel)

            switch viewModel.mode {
            case .search:
                BrickResultsTable(
                    rows: viewModel.rows,
                    selectedBrick: $viewModel.selectedBrick,
                    sortOrder: $viewModel.sortOrder,
                    isScanning: viewModel.isScanning
                )
                if let brick = viewModel.selectedBrick {
                    BrickDetails(row: BrickRow(brick: brick))
                }
            case .check:
                CheckResultsTable(rows: viewModel.mismatches, selection: $viewModel.selectedMismatch,
                                  isScanning: viewModel.isScanning)
            }

            Button(startTitle) {
                if viewModel.isScanning {
                    viewModel.stop()
                } else {
                    switch viewModel.mode {
                    case .search where viewModel.storesResults:
                        viewModel.scan(store: storeViewModel)
                    case .search:
                        viewModel.scan()
                    case .check:
                        viewModel.check(store: storeViewModel)
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!viewModel.isScanning && !canStart)
        }
        .padding()
        .frame(minWidth: 480, minHeight: 560)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url): viewModel.loadProfile(from: url)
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
}

extension ScanView {
    private var startTitle: LocalizedStringKey {
        if viewModel.isScanning { return "Stop" }
        switch viewModel.mode {
        case .search: return "Scan"
        case .check: return "Prüfen"
        }
    }

    /// Suche mit Ablage und Prüfung brauchen eine geöffnete, nicht ladende Datenbank; die Prüfung zusätzlich eine Reihe.
    private var canStart: Bool {
        switch viewModel.mode {
        case .search:
            !(viewModel.storesResults && storeViewModel.isLoading)
        case .check:
            storeViewModel.store != nil && !storeViewModel.isLoading && viewModel.checkSeries != nil
        }
    }
}

/// Begrenzt laufende Statusaktualisierungen auf diesen Ansichtsbereich.
private struct ScanStatus: View {
    @Bindable var viewModel: ScanViewModel

    var body: some View {
        VStack(spacing: 16) {
            if let phase = viewModel.phaseProgress, let path = viewModel.progressPath {
                let preparation = path.preparationPhase
                if phase.isPreparing {
                    Text(viewModel.isScanning ? "Vorbereitung: \(preparation)…" : "Vorbereitung nicht abgeschlossen: \(preparation)")
                } else {
                    Text("Vorbereitung abgeschlossen: \(preparation)")
                }
                Text("Vorbereitung: \(RunDurationFormat.share(phase.preparationDuration, of: phase.elapsed))")
                if !phase.isPreparing {
                    if let duration = phase.searchDuration {
                        Text("\(path.searchPhase): \(phase.searchFraction, format: .percent.precision(.fractionLength(0))) | \(RunDurationFormat.share(duration, of: phase.elapsed))")
                    }
                    Text("Bereiche: \(phase.completedRanges) von \(phase.totalRanges) abgeschlossen")
                }
            }
            if viewModel.profile.collectsProgress, let progress = viewModel.progress {
                VStack(alignment: .leading, spacing: 6) {
                    Text(viewModel.mode == .search
                         ? "Fortschritt: \(progress, format: .percent.precision(.fractionLength(0))) | Ziegel: \(viewModel.receivedBrickCount, format: .number)"
                         : "Fortschritt: \(progress, format: .percent.precision(.fractionLength(0))) | Bereiche: \(viewModel.checkedCount, format: .number)")
                        .monospacedDigit()
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else if viewModel.profile.collectsProgress && viewModel.isScanning && viewModel.phaseProgress?.isPreparing != true {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Erster Bereich läuft…")
                    ProgressView()
                        .progressViewStyle(.linear)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if viewModel.isScanning || !viewModel.resultDescription.isEmpty {
                Text("Laufzeit: \(viewModel.elapsed, format: RunDurationFormat.style)")
                    .monospacedDigit()
            }
            switch viewModel.mode {
            case .search:
                Text("Ziegel: \(viewModel.brickCount, format: .number)")
                    .monospacedDigit()
            case .check:
                Text("Geprüft: \(viewModel.checkedCount, format: .number) · übereinstimmend: \(viewModel.matchedCount, format: .number) · abweichend: \(viewModel.mismatches.count, format: .number)")
                    .monospacedDigit()
                if viewModel.isSelfCheck {
                    Text("Selbstprüfung – Prüfverfahren entspricht der Reihe; keine unabhängige Prüfung.")
                        .foregroundStyle(.secondary)
                }
            }
            if let tripletCount = viewModel.tripletCount {
                Text("Tripel: \(tripletCount, format: .number)")
                    .monospacedDigit()
            }
            if let statistics = viewModel.filterStatistics, let path = viewModel.progressPath {
                Text("Filter: \(FilterStatisticsText.summary(statistics, for: path))")
                    .monospacedDigit()
                    .textSelection(.enabled)
            } else if let hint = FilterStatisticsText.unavailableHint(for: viewModel.profile) {
                Text("Filter: \(hint)")
                    .foregroundStyle(.secondary)
            }
            if !viewModel.resultDescription.isEmpty {
                Text(viewModel.resultDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Editierbare Sucheinstellungen ohne Datei- oder Suchlogik.
private struct ProfileEditor: View {
    @Bindable var viewModel: ScanViewModel

    let storeURL: URL?
    /// Reihen der geöffneten Ablage für den Prüfmodus.
    let series: [BrickStoreSQLite.Series]

    /// Beschreibung des gewählten Suchwegs; nil bei nicht existierender Kombination.
    private var path: BrickSearchPath? { viewModel.profile.search.path }

    private var pathName: String {
        CapabilityText.pathName(viewModel.profile.search.algorithm, viewModel.profile.search.mode)
    }

    var body: some View {
        Form {
            Section("Modus") {
                Picker("Modus", selection: $viewModel.mode) {
                    Text("Suche").tag(ScanMode.search)
                    Text("Prüfung").tag(ScanMode.check)
                }
                .pickerStyle(.segmented)
                .help("Prüfung: Der Suchweg unten rechnet die abgelegten Bereiche einer Reihe nach und vergleicht sie mit dem Bestand.")
            }
            Section("Profil") {
                TextField("Profilname", text: $viewModel.profile.name)
                TextField("Notiz", text: $viewModel.profile.note, axis: .vertical)
                    .lineLimit(2...5)
            }
            Section("Suchweg") {
                Picker("Algorithmus", selection: $viewModel.profile.search.algorithm) {
                    ForEach(BrickSearchAlgorithm.allCases, id: \.self) { algorithm in
                        Text(algorithm.title).tag(algorithm)
                    }
                }
                // Ausführungsarten ohne Suchweg für das gewählte Verfahren sind gesperrt.
                Picker("Ausführung", selection: $viewModel.profile.search.mode) {
                    ForEach(BrickSearchMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                            .disabled(BrickSearchPath.find(algorithm: viewModel.profile.search.algorithm, mode: mode) == nil)
                    }
                }
                .pickerStyle(.segmented)
                // Optionen kommen aus dem Core; jede Achse wird ein eigener Picker.
                ForEach(path?.options ?? []) { axis in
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
            .onChange(of: viewModel.profile.search.algorithm) { _, algorithm in
                viewModel.profile.search.options = [:]
                viewModel.profile.search.mode = algorithm.preferredMode
            }
            .onChange(of: viewModel.profile.search.mode) { viewModel.profile.search.options = [:] }
            if viewModel.mode == .check {
                checkSection
            } else {
                runSection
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
        .textFieldStyle(.roundedBorder)
    }

    /// Lauf einer Suche: Ablage, Bereiche, Worker und Bereichsgröße.
    private var runSection: some View {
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
            // Bereiche der größten Kante a wie bei `--ranges`; ungültige Eingaben werden verworfen.
            TextField("Bereiche (größte Kante)", value: $viewModel.profile.run.ranges,
                      format: RunProfile.EdgeRangeListFormat(), prompt: Text("1-1000,5001-6000"))
            if viewModel.profile.run.minEdge != 1 {
                LabeledContent("Kleinste Kante ab", value: viewModel.profile.run.minEdge.formatted(.number))
            }
            TextField("Workerzahl", value: $viewModel.profile.run.workers, format: .number)
            TextField("Bereichsgröße", value: $viewModel.profile.run.rangeSize, format: .number)
        }
    }

    /// Lauf einer Prüfung: Reihe der geöffneten Ablage, Recheck, Einschränkung und Worker.
    /// Untergrenze und Bereichsgröße bestimmt der Prüflauf aus der Reihe.
    private var checkSection: some View {
        Section("Prüfung") {
            if storeURL == nil {
                Text("Keine Datenbank geöffnet").foregroundStyle(.secondary)
            } else {
                Picker("Reihe", selection: $viewModel.checkSeries) {
                    Text("Bitte wählen").tag(String?.none)
                    ForEach(series) { item in
                        Text("\(item.id) | \(item.name) – \(item.ranges.formatted(.number)) Bereiche, \(item.checkedRanges.formatted(.number)) geprüft")
                            .tag(Optional(item.name))
                    }
                }
                Toggle("Bestandene Bereiche erneut prüfen", isOn: $viewModel.recheck)
                    .help("Wie --recheck: auch Bereiche prüfen, die dieses Verfahren schon bestanden hat, z. B. für Wiederholungsmessungen.")
                TextField("Bereiche einschränken (leer = alle)", value: $viewModel.checkWithin,
                          format: OptionalEdgeRangeListFormat(), prompt: Text("1-1000000"))
                TextField("Workerzahl", value: $viewModel.profile.run.workers, format: .number)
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
            TextField(descriptor.guiLabel, value: $viewModel.profile.addOns[dynamicMember: keyPath], format: .number)
        }
    }

    /// Wegabhängiges Add-on: nicht unterstützt und aus → deaktiviert; eingeschaltet → Wert bleibt mit Hinweis.
    @ViewBuilder
    private func pathAddOn<Content: View>(_ addOn: BrickSearchAddOn, isOn: Bool, @ViewBuilder control: () -> Content) -> some View {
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

    /// Bindung an den Wert einer Achse; ohne Auswahl gilt der Standard.
    private func optionBinding(_ axis: BrickSearchOptionAxis) -> Binding<String> {
        Binding(
            get: { viewModel.profile.search.options[axis.key] ?? axis.defaultValue },
            set: { viewModel.profile.search.options[axis.key] = $0 == axis.defaultValue ? nil : $0 }
        )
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
    ScanView(viewModel: ScanViewModel(), storeViewModel: StoreViewModel())
}

#Preview("Ergebnisse und Details") {
    let model = ScanViewModel(batchSearch: { profile, deliver in
        let bricks = [Brick(a: 240, b: 117, c: 44), Brick(a: 480, b: 234, c: 88)].compactMap { $0 }
        await deliver(profile.run.span, bricks, nil, nil)
    })
    ScanView(viewModel: model, storeViewModel: StoreViewModel())
        .task {
            model.scan()
            await model.scanTask?.value
            model.selectedBrick = model.rows.first?.brick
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
