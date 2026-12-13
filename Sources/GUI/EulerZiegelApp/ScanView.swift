import SwiftUI
import EulerZiegelCore
import UniformTypeIdentifiers

/// Suchoberfläche mit gemeinsamem JSON-Profil für CLI und GUI.
struct ScanView: View {
    @Bindable var viewModel: ScanViewModel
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

            ProfileEditor(viewModel: viewModel)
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

            BrickResultsTable(viewModel: viewModel)
            if let brick = viewModel.selectedBrick {
                BrickDetails(row: BrickRow(brick: brick))
            }

            Button(viewModel.isScanning ? "Stop" : "Scan") {
                if viewModel.isScanning {
                    viewModel.stop()
                } else {
                    viewModel.scan()
                }
            }
            .buttonStyle(.borderedProminent)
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
        .alert("Profil konnte nicht verwendet werden", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}

/// Begrenzt laufende Statusaktualisierungen auf diesen Ansichtsbereich.
private struct ScanStatus: View {
    @Bindable var viewModel: ScanViewModel

    var body: some View {
        VStack(spacing: 16) {
            if let phase = viewModel.phaseProgress {
                let preparation = viewModel.progressAlgorithm == .euclid
                    ? (viewModel.progressMode == .sidePairs ? "Primitive Seitenpaare erzeugen" : "Tripelgraph erzeugen")
                    : "Suche vorbereiten"
                if phase.isPreparing {
                    Text(viewModel.isScanning ? "Vorbereitung: \(preparation)…" : "Vorbereitung nicht abgeschlossen: \(preparation)")
                } else {
                    Text("Vorbereitung abgeschlossen: \(preparation)")
                }
                Text("Vorbereitung: \(timeText(phase.preparationDuration, total: phase.elapsed))")
                if !phase.isPreparing {
                    let label: String = switch (viewModel.progressMode, viewModel.progressAlgorithm) {
                    case (.sidePairs, .euclid): "Skalieren und Suchen"
                    case (.sidePairs, .bruteForce): "Seitenpaare und Suche"
                    case (.sidePairs, .gaussian): "Zerlegen und Suchen"
                    default: "Suche"
                    }
                    if let duration = phase.searchDuration {
                        Text("\(label): \(phase.searchFraction, format: .percent.precision(.fractionLength(0))) | \(timeText(duration, total: phase.elapsed))")
                    }
                    Text("Bereiche: \(phase.completedRanges) von \(phase.totalRanges) abgeschlossen")
                }
            }
            if viewModel.profile.addOns.enabled, viewModel.profile.addOns.general.progress, let progress = viewModel.progress {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Fortschritt: \(progress, format: .percent.precision(.fractionLength(0))) | Ziegel: \(viewModel.receivedBrickCount, format: .number)")
                        .monospacedDigit()
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else if viewModel.profile.addOns.enabled && viewModel.profile.addOns.general.progress && viewModel.isScanning && viewModel.phaseProgress?.isPreparing != true {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Erster Bereich läuft…")
                    ProgressView()
                        .progressViewStyle(.linear)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if viewModel.isScanning || !viewModel.resultDescription.isEmpty {
                Text("Laufzeit: \(viewModel.elapsed.formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated)))")
                    .monospacedDigit()
            }
            Toggle("Nur primitive Ziegel", isOn: $viewModel.onlyPrimitive)
            Text("Ziegel: \(viewModel.brickCount, format: .number) sichtbar / \(viewModel.totalBrickCount, format: .number) insgesamt")
                .monospacedDigit()
            if let tripletCount = viewModel.tripletCount {
                Text("Tripel: \(tripletCount, format: .number)")
                    .monospacedDigit()
            }
            if let statistics = viewModel.filterStatistics {
                Text("Filter: \(FilterStatisticsText.summary(statistics))")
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

    private func timeText(_ duration: Duration, total: Duration) -> String {
        func seconds(_ value: Duration) -> Double {
            let parts = value.components
            return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
        }
        let value = seconds(duration)
        let overall = seconds(total)
        let fraction = overall > 0 ? value / overall : 0
        return "\(value.formatted(.number.precision(.fractionLength(1)))) s (\(fraction.formatted(.percent.precision(.fractionLength(0)))))"
    }
}

/// Zeigt die gefundenen Ziegel mit numerischer Sortierung über die Spaltenköpfe.
private struct BrickResultsTable: View {
    @Bindable var viewModel: ScanViewModel
    @State private var pageIndex = 0

    var body: some View {
        let page = ResultPage(count: viewModel.rows.count, requestedIndex: pageIndex)
        VStack {
            Table(Array(viewModel.rows[page.range]), selection: $viewModel.selectedBrick, sortOrder: $viewModel.sortOrder) {
            TableColumn("a", value: \BrickRow.a) { row in
                Text(row.a.formatted()).monospacedDigit()
            }
            TableColumn("b", value: \BrickRow.b) { row in
                Text(row.b.formatted()).monospacedDigit()
            }
            TableColumn("c", value: \BrickRow.c) { row in
                Text(row.c.formatted()).monospacedDigit()
            }
        }
            .frame(minHeight: 180)
            .overlay {
                if viewModel.rows.isEmpty && !viewModel.isScanning {
                    Text(viewModel.totalBrickCount == 0 ? "Keine Ergebnisse" : "Keine primitiven Ziegel im Ergebnis")
                        .foregroundStyle(.secondary)
                        .allowsHitTesting(false)
                }
            }
            if page.pageCount > 1 {
                HStack {
                    Button("Erste") { pageIndex = 0 }
                        .disabled(page.index == 0)
                    Button("Zurück") { pageIndex = page.index - 1 }
                        .disabled(page.index == 0)
                    Text("Seite \(page.index + 1, format: .number) von \(page.pageCount, format: .number)")
                        .monospacedDigit()
                    Button("Weiter") { pageIndex = page.index + 1 }
                        .disabled(page.index + 1 >= page.pageCount)
                    Button("Letzte") { pageIndex = page.pageCount - 1 }
                        .disabled(page.index + 1 >= page.pageCount)
                }
            }
        }
        .onChange(of: pageIndex) { _, _ in viewModel.selectedBrick = nil }
        .onChange(of: viewModel.onlyPrimitive) { _, _ in pageIndex = 0 }
        .onChange(of: viewModel.sortOrder) { _, _ in pageIndex = 0 }
        .onChange(of: viewModel.isScanning) { _, scanning in
            if scanning { pageIndex = 0 }
        }
    }
}

/// Eigenschaften der gewählten Zeile; Diagonalen sind ausdrücklich Näherungen.
private struct BrickDetails: View {
    let row: BrickRow

    var body: some View {
        GroupBox("Ziegeldetails") {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Kanten: \(row.a, format: .number) × \(row.b, format: .number) × \(row.c, format: .number)")
                    Text(row.brick.isPrimitive ? "Primitiv (ggT = 1)" : "Skalierung (ggT > 1)")
                    Text("Form a:b:c ≈ 1 : \(row.relativeB.formatted(.number.precision(.fractionLength(6)))) : \(row.relativeC.formatted(.number.precision(.fractionLength(6))))")
                    Text("Volumen: \(row.volume.formatted(.number.precision(.fractionLength(0))))")
                    DisclosureGroup("Diagonalen (Näherungswerte)") {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ab ≈ \(row.faceDiagonalAB.formatted(.number.precision(.fractionLength(6))))")
                            Text("ac ≈ \(row.faceDiagonalAC.formatted(.number.precision(.fractionLength(6))))")
                            Text("bc ≈ \(row.faceDiagonalBC.formatted(.number.precision(.fractionLength(6))))")
                            Text("Raumdiagonale ≈ \(row.spaceDiagonal.formatted(.number.precision(.fractionLength(6))))")
                            Text("Gerundete Werte belegen keine Ganzzahligkeit.")
                                .font(.caption)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
            }
            .frame(maxHeight: 180)
        }
    }
}

/// Editierbare Sucheinstellungen ohne Datei- oder Suchlogik.
private struct ProfileEditor: View {
    @Bindable var viewModel: ScanViewModel

    /// Beschreibung des gewählten Suchwegs; nil bei nicht existierender Kombination.
    private var path: BrickSearchPath? { viewModel.profile.search.path }

    private var pathName: String {
        CapabilityText.pathName(viewModel.profile.search.algorithm, viewModel.profile.search.mode)
    }

    var body: some View {
        Form {
            Section("Profil") {
                TextField("Profilname", text: $viewModel.profile.name)
                TextField("Notiz", text: $viewModel.profile.note, axis: .vertical)
                    .lineLimit(2...5)
            }
            Section("Suchweg") {
                Picker("Algorithmus", selection: $viewModel.profile.search.algorithm) {
                    Text("Euklid").tag(BrickSearchAlgorithm.euclid)
                    Text("Brute Force").tag(BrickSearchAlgorithm.bruteForce)
                    Text("Gauß").tag(BrickSearchAlgorithm.gaussian)
                }
                Picker("Ausführung", selection: $viewModel.profile.search.mode) {
                    Text("Direkt").tag(BrickSearchMode.direct)
                        .disabled(BrickSearchPath.find(algorithm: viewModel.profile.search.algorithm, mode: .direct) == nil)
                    Text("SidePairs").tag(BrickSearchMode.sidePairs)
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
            .onChange(of: viewModel.profile.search.algorithm) { viewModel.profile.search.options = [:] }
            .onChange(of: viewModel.profile.search.mode) { viewModel.profile.search.options = [:] }
            Section("Lauf") {
                TextField("Start", value: $viewModel.profile.run.start, format: .number)
                TextField("Ende", value: $viewModel.profile.run.end, format: .number)
                TextField("Workerzahl", value: $viewModel.profile.run.workers, format: .number)
                TextField("Bereichsgröße", value: $viewModel.profile.run.rangeSize, format: .number)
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
    ScanView(viewModel: ScanViewModel())
}

#Preview("Ergebnisse und Details") {
    let model = ScanViewModel { _ in
        [Brick(a: 240, b: 117, c: 44), Brick(a: 480, b: 234, c: 88)].compactMap { $0 }
    }
    ScanView(viewModel: model)
        .task {
            model.scan()
            await model.scanTask?.value
            model.selectedBrick = model.rows.first?.brick
        }
}
