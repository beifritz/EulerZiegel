import SwiftUI
import UniformTypeIdentifiers

/// Zeigt die Abdeckung und den Prüfstand der Reihen einer gewählten SQLite-Ablage.
struct SeriesListView: View {
    @Bindable var viewModel: StoreViewModel
    @State private var isImporting = false

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Reihen").font(.title)
                Spacer()
                if let url = viewModel.storeURL {
                    Text(url.lastPathComponent)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .help(url.path)
                }
                Button("Datenbank öffnen…") { isImporting = true }
                    .disabled(viewModel.isLoading)
            }
            if viewModel.isLoading {
                ProgressView("Datenbank wird gelesen …")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.store == nil {
                ContentUnavailableView("Keine Datenbank geöffnet", systemImage: "externaldrive")
            } else if viewModel.series.isEmpty {
                ContentUnavailableView("Keine Reihen vorhanden", systemImage: "tablecells")
            } else {
                Table(viewModel.series) {
                    TableColumn("Reihe", value: \.name)
                        .width(min: 200, ideal: 320)
                    TableColumn("Bereiche") { Text($0.ranges, format: .number) }
                    TableColumn("Größte Kante") { row in
                        if let edge = row.upperEdge {
                            Text(edge, format: .number)
                        } else {
                            Text("–")
                        }
                    }
                    TableColumn("Ziegel") { Text($0.bricks, format: .number) }
                    TableColumn("Geprüfte Bereiche") { Text($0.checkedRanges, format: .number) }
                }
            }
        }
        .padding()
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [UTType(filenameExtension: "sqlite") ?? .database]) { result in
            switch result {
            case .success(let url):
                Task {
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    // Das Modell stellt den Fehler für den Dialog bereit.
                    try? await viewModel.open(url: url)
                }
            case .failure(let error):
                viewModel.errorMessage = error.localizedDescription
            }
        }
        .alert("Datenbank konnte nicht geladen werden", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}

extension BrickStoreSQLite.Series: Identifiable {}
