import SwiftUI
import EulerZiegelCore
import UniformTypeIdentifiers

/// Bereich „Profil“: Profileditor im Scan, Bestand und Prüfauftrag in der Prüfung.
struct ProfilePane: View {
    @Bindable var viewModel: ScanViewModel
    let storage: StoreViewModel
    let request: CheckRequest?
    let locked: Bool

    var body: some View {
        if let request {
            CheckPane(pane: .profile, request: request, storage: storage, locked: locked)
                .id(request.series.id)
        } else {
            ProfileEditor(viewModel: viewModel, storeURL: storage.storeURL)
                .disabled(locked)
        }
    }
}

/// Laden und Speichern des JSON-Profils in der Kopfzeile „Profil“.
struct ProfileActions: View {
    let viewModel: ScanViewModel
    let locked: Bool
    @State private var isImporting = false
    @State private var isExporting = false
    @State private var exportItem: ProfileExport?

    var body: some View {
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
    }
}

/// Übergibt bereits validierte JSON-Daten an den systemeigenen Speicherdialog.
private struct ProfileExport: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { item in item.data }
    }
}
