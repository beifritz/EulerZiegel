import SwiftUI
import UniformTypeIdentifiers

/// Suchoberfläche mit gemeinsamem JSON-Profil für CLI und GUI.
struct ScanView: View {
    @Bindable var viewModel: ScanViewModel
    @State private var isImporting = false
    @State private var isExporting = false
    @State private var exportItem: ProfileExport?

    var body: some View {
        VStack(spacing: 16) {
            Text("EulerZiegel")
                .font(.title)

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
            if viewModel.isScanning {
                ProgressView("Suche läuft…")
                    .progressViewStyle(.linear)
            }
            Text("Euler-Bricks: \(viewModel.brickCount)")
                .monospacedDigit()
            if !viewModel.resultDescription.isEmpty {
                Text(viewModel.resultDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            BrickResultsTable(viewModel: viewModel)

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

/// Zeigt die gefundenen Ziegel mit numerischer Sortierung über die Spaltenköpfe.
private struct BrickResultsTable: View {
    @Bindable var viewModel: ScanViewModel

    var body: some View {
        Table(viewModel.rows, sortOrder: $viewModel.sortOrder) {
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
                Text("Keine Ergebnisse")
                    .foregroundStyle(.secondary)
                    .allowsHitTesting(false)
            }
        }
    }
}

/// Editierbare Sucheinstellungen ohne Datei- oder Suchlogik.
private struct ProfileEditor: View {
    @Bindable var viewModel: ScanViewModel

    var body: some View {
        Form {
            TextField("Profilname", text: $viewModel.profileName)
            TextField("Start", text: $viewModel.startText)
            TextField("Ende", text: $viewModel.endText)
            Picker("Verfahren", selection: $viewModel.strategy) {
                Text("SidePair").tag(RunProfile.Strategy.sidePair)
                Text("Euklid (Referenz)").tag(RunProfile.Strategy.euclid)
                Text("Brute Force (direkt)").tag(RunProfile.Strategy.bruteForce)
            }
            if viewModel.strategy == .sidePair {
                Picker("Generator", selection: $viewModel.generator) {
                    Text("MN").tag(RunProfile.Generator.mn)
                    Text("Brute Force").tag(RunProfile.Generator.bruteForce)
                }
                if viewModel.generator == .bruteForce {
                    Picker("Filter", selection: $viewModel.filters) {
                        Text("Keine").tag(RunProfile.Filters.none)
                        Text("Parität").tag(RunProfile.Filters.parity)
                        Text("Residuen").tag(RunProfile.Filters.residues)
                        Text("Parität + Residuen").tag(RunProfile.Filters.parityAndResidues)
                    }
                }
            }
            Picker("Parität", selection: $viewModel.parity) {
                Text("Keine Einschränkung").tag(RunProfile.Parity.none)
                Text("Odd-Stride").tag(RunProfile.Parity.oddStride)
            }
            .disabled(viewModel.strategy != .bruteForce)
        }
        .textFieldStyle(.roundedBorder)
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
