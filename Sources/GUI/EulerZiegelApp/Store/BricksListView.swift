import SwiftUI
import EulerZiegelCore

/// Zeigt die gespeicherten Ziegel einer frei wählbaren Ergebnisreihe.
struct BricksListView: View {
    let viewModel: StoreViewModel
    @State private var selectedSeries: String?

    var body: some View {
        StoreView(title: "Ziegel", viewModel: viewModel) {
            if let first = viewModel.series.first {
                let name = viewModel.series.first { $0.name == selectedSeries }?.name ?? first.name
                Picker("Reihe", selection: Binding(get: { name }, set: { selectedSeries = $0 })) {
                    ForEach(viewModel.series) { series in
                        Text(verbatim: series.name).tag(series.name)
                    }
                }
                StoredBrickTable(viewModel: viewModel, series: name)
                    .id(name)
            } else {
                ContentUnavailableView("Keine Reihen vorhanden", systemImage: "tablecells")
            }
        }
        .onChange(of: viewModel.storeURL) { selectedSeries = nil }
    }
}

/// Ein Reihenwechsel setzt Auswahl, Sortierung und Seite gemeinsam zurück.
private struct StoredBrickTable: View {
    let viewModel: StoreViewModel
    let series: String
    @State private var rows: [BrickRow] = []
    @State private var selectedBrick: Brick?
    @State private var sortOrder = [KeyPathComparator(\BrickRow.a), KeyPathComparator(\BrickRow.b), KeyPathComparator(\BrickRow.c)]
    @State private var isLoading = true

    var body: some View {
        VStack {
            if isLoading {
                ProgressView("Ziegel werden geladen …")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                BrickResultsTable(rows: rows, selectedBrick: $selectedBrick, sortOrder: $sortOrder)
                    .onChange(of: sortOrder) {
                        selectedBrick = nil
                        rows.sort(using: sortOrder)
                    }
                if let selectedBrick {
                    BrickDetails(row: BrickRow(brick: selectedBrick))
                }
            }
        }
        // Liest nach jeder Änderung des Bestands neu; Sortierung und Auswahl bleiben erhalten.
        .task(id: viewModel.revision) {
            defer { isLoading = false }
            do {
                let result = try await viewModel.bricks(series: series)
                guard !Task.isCancelled else { return }
                rows = result.sorted(using: sortOrder)
            } catch {
                if !Task.isCancelled { viewModel.errorMessage = error.localizedDescription }
            }
        }
    }
}

#Preview("Ziegel ohne Ablage") {
    BricksListView(viewModel: StoreViewModel())
        .frame(width: 800, height: 500)
}

#if DEBUG
#Preview("Ziegel mit Beispieldaten") {
    @Previewable @State var model = StoreViewModel()
    BricksListView(viewModel: model)
        .frame(width: 900, height: 560)
        .previewStore(model)
}
#endif
