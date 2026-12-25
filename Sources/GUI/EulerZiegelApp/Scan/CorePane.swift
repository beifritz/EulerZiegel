import SwiftUI
import EulerZiegelCore

/// Bereich „Core“: Laufanzeige des Scans oder der Prüfung.
struct CorePane: View {
    let viewModel: ScanViewModel
    let storage: StoreViewModel
    let request: CheckRequest?
    let locked: Bool
    @State private var showsDimensions = true
    /// Takt von „Dimensionen“ in Millisekunden; bleibt über Neustarts erhalten.
    @AppStorage("dimensionsIntervalMilliseconds") private var dimensionsInterval = 1_000.0

    var body: some View {
        if let request {
            CheckPane(pane: .core, request: request, storage: storage, locked: locked)
                .id(request.series.id)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ScanStatus(viewModel: viewModel, storage: storage)
                    DisclosureGroup("Dimensionen", isExpanded: $showsDimensions) {
                        DimensionsPane(summary: viewModel.dimensions, selected: viewModel.selectedBrick,
                                       span: viewModel.profile.run.span, interval: $dimensionsInterval)
                            .padding(.top, 4)
                    }
                }
                .padding(10)
            }
            .onChange(of: dimensionsInterval, initial: true) {
                viewModel.dimensionsInterval = .milliseconds(Int(dimensionsInterval))
            }
        }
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
            // Ein Scan ohne Ablage hält seine Zeile frei, damit die Anzeige beim Erscheinen
            // von „Nicht gesichert“ nicht springt.
            if !viewModel.storesResults {
                let unsaved = viewModel.hasUnsavedResults && !viewModel.isScanning
                UnsavedNotice(viewModel: viewModel, storage: storage)
                    .opacity(unsaved ? 1 : 0)
                    .disabled(!unsaved)
                    .accessibilityHidden(!unsaved)
            }
            // Der Takt liest Zustand und offene Teilstücke der nicht beobachtbaren `RunControl`.
            TimelineView(.animation(minimumInterval: 0.5, paused: !viewModel.isScanning)) { _ in
                CoreActivityView(
                    snapshot: viewModel.phaseProgress, settings: viewModel.runSettings,
                    isRunning: viewModel.isScanning,
                    state: viewModel.control?.state,
                    outstandingChunks: viewModel.control?.outstandingChunks ?? 0,
                    brickCount: viewModel.isScanning ? viewModel.receivedBrickCount : viewModel.brickCount,
                    tripletCount: viewModel.tripletCount, filterStatistics: viewModel.filterStatistics,
                    activeCount: viewModel.activePackageCount, saving: viewModel.saveStatus
                )
            }
            if !viewModel.resultDescription.isEmpty {
                Text(viewModel.resultDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
