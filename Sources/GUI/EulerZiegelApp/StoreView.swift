import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Gemeinsamer Ladezustand der Ansichten einer Ergebnisablage.
struct StoreView<Content: View>: View {
    let title: LocalizedStringKey
    @Bindable var viewModel: StoreViewModel
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 16) {
            Text(title).font(.title).frame(maxWidth: .infinity, alignment: .leading)
            if viewModel.isLoading {
                ProgressView("Datenbank wird gelesen …")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.store == nil {
                ContentUnavailableView("Keine Datenbank geöffnet", systemImage: "externaldrive",
                                       description: Text("Öffne eine Datenbank in der Seitenleiste oder lege dort eine neue an."))
            } else {
                content()
            }
        }
        .padding()
    }
}

/// Gemeinsame Datenbankverwaltung am Fuß der Seitenleiste.
struct StoreControls: View {
    @Bindable var viewModel: StoreViewModel
    @State private var isImporting = false
    private let databaseType = UTType(filenameExtension: "sqlite") ?? .database

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Text("Datenbank").font(.headline)
            if let url = viewModel.storeURL {
                Text(url.lastPathComponent)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(url.path)
            } else {
                Text("Keine geöffnet").foregroundStyle(.secondary)
                if let last = viewModel.lastStoreURL {
                    Button {
                        Task { await viewModel.reopenLastStore() }
                    } label: {
                        Label("Zuletzt: \(last.lastPathComponent)", systemImage: "clock.arrow.circlepath")
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    .help(last.path)
                }
            }
            Button("Öffnen…", systemImage: "folder") { isImporting = true }
            Button("Neu…", systemImage: "plus") { createDatabase() }
            Button("Schließen", systemImage: "eject") { viewModel.close() }
                .disabled(viewModel.store == nil)
        }
        .buttonStyle(.borderless)
        .padding()
        .disabled(viewModel.isLoading || viewModel.isSaving)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [databaseType]) { result in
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
        .alert("Datenbankfehler", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func createDatabase() {
        let panel = NSSavePanel()
        panel.title = String(localized: "Neue Datenbank")
        panel.nameFieldStringValue = "EulerZiegel.sqlite"
        panel.allowedContentTypes = [databaseType]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        Task {
            // Der gemeinsame Fehlerdialog zeigt auch Fehler beim Anlegen.
            try? await viewModel.create(url: url)
        }
    }
}
