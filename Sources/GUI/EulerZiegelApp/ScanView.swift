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
            if viewModel.isScanning {
                if let progress = viewModel.progress {
                    ProgressView(value: progress) {
                        Text("Bereiche abgeschlossen: \(progress, format: .percent.precision(.fractionLength(0)))")
                    }
                    .progressViewStyle(.linear)
                } else {
                    ProgressView("Vorbereitung / erster Bereich läuft…")
                        .progressViewStyle(.linear)
                }
            }
            if viewModel.isScanning || !viewModel.resultDescription.isEmpty {
                Text("Laufzeit: \(viewModel.elapsed.formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated)))")
                    .monospacedDigit()
            }
            Toggle("Nur primitive Ziegel", isOn: $viewModel.onlyPrimitive)
            Text("Ziegel: \(viewModel.brickCount, format: .number) sichtbar / \(viewModel.totalBrickCount, format: .number) insgesamt")
                .monospacedDigit()
            if !viewModel.resultDescription.isEmpty {
                Text(viewModel.resultDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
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
                            Text("ab ≈ \(row.diagonalAB.formatted(.number.precision(.fractionLength(6))))")
                            Text("ac ≈ \(row.diagonalAC.formatted(.number.precision(.fractionLength(6))))")
                            Text("bc ≈ \(row.diagonalBC.formatted(.number.precision(.fractionLength(6))))")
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

    var body: some View {
        Form {
            TextField("Profilname", text: $viewModel.profileName)
            NumberInput("Start", text: $viewModel.startText)
            NumberInput("Ende", text: $viewModel.endText)
            NumberInput("Workerzahl", text: $viewModel.workersText)
            NumberInput("Bereichsgröße", text: $viewModel.rangeSizeText)
            Picker("Algorithmus", selection: $viewModel.algorithm) {
                Text("Euklid").tag(BrickSearchAlgorithm.euclid)
                Text("Brute Force").tag(BrickSearchAlgorithm.bruteForce)
            }
            Picker("Ausführung", selection: $viewModel.mode) {
                Text("Direkt").tag(BrickSearchMode.direct)
                Text("SidePairs").tag(BrickSearchMode.sidePairs)
            }
            .pickerStyle(.segmented)
            Picker("Filter", selection: $viewModel.filters) {
                Text("Keine").tag(RunProfile.Filters.none)
                Text("Parität").tag(RunProfile.Filters.parity)
                Text("Residuen").tag(RunProfile.Filters.residues)
                Text("Parität + Residuen").tag(RunProfile.Filters.parityAndResidues)
            }

        }
        .textFieldStyle(.roundedBorder)
    }
}

/// Formatiert gültige Zahlen nach Abschluss der Bearbeitung.
private struct NumberInput: View {
    let title: LocalizedStringKey
    @Binding var text: String
    @FocusState private var isFocused: Bool

    init(_ title: LocalizedStringKey, text: Binding<String>) {
        self.title = title
        self._text = text
    }

    var body: some View {
        TextField(title, text: $text)
            .focused($isFocused)
            .onSubmit { format() }
            .onChange(of: isFocused) { _, focused in
                if !focused { format() }
            }
    }

    private func format() {
        if let value = InputNumber.parse(text) {
            text = InputNumber.format(value)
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
    ScanView(viewModel: ScanViewModel())
}

#Preview("Ergebnisse und Details") {
    let model = ScanViewModel { _ in
        [Brick(a: 240, b: 117, c: 44), Brick(a: 480, b: 234, c: 88)]
    }
    ScanView(viewModel: model)
        .task {
            model.scan()
            await model.scanTask?.value
            model.selectedBrick = model.rows.first?.brick
        }
}
