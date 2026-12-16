import SwiftUI
import UniformTypeIdentifiers

/// Gemeinsamer Dateidialog und Ladezustand der Ansichten einer Ergebnisablage.
struct StoreView<Content: View>: View {
    let title: LocalizedStringKey
    @Bindable var viewModel: StoreViewModel
    @ViewBuilder let content: () -> Content
    @State private var isImporting = false

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text(title).font(.title)
                Spacer()
                if let url = viewModel.storeURL {
                    Text(url.lastPathComponent)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .help(url.path)
                }
                Button("Datenbank öffnen…") { isImporting = true }
                    .disabled(viewModel.isLoading || viewModel.isSaving)
            }
            if viewModel.isLoading {
                ProgressView("Datenbank wird gelesen …")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.store == nil {
                ContentUnavailableView("Keine Datenbank geöffnet", systemImage: "externaldrive")
            } else {
                content()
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
