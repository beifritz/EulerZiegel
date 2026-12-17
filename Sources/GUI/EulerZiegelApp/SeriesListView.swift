import SwiftUI

/// Zeigt die Abdeckung und den Prüfstand der Reihen einer gewählten SQLite-Ablage.
///
/// „Prüfen…“ öffnet für die gewählte Reihe einen Prüflauf; das Prüfverfahren startet mit
/// Suchweg und Ausführungsparametern des Scan-Profils.
struct SeriesListView: View {
    let viewModel: StoreViewModel
    /// Aktuelles Scan-Profil; belegt das Prüfverfahren beim Öffnen vor.
    let profile: RunProfile
    @State private var selection: BrickStoreSQLite.Series.ID?
    @State private var checkSeries: BrickStoreSQLite.Series?
    @State private var checkViewModel: CheckViewModel?

    var body: some View {
        StoreView(title: "Reihen", viewModel: viewModel) {
            if viewModel.series.isEmpty {
                ContentUnavailableView("Keine Reihen vorhanden", systemImage: "tablecells")
            } else {
                VStack(alignment: .trailing) {
                    Table(viewModel.series, selection: $selection) {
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
                    .contextMenu(forSelectionType: BrickStoreSQLite.Series.ID.self) { ids in
                        Button("Prüfen…") { openCheck(ids.first) }
                            .disabled(ids.count != 1 || viewModel.isSaving)
                    }
                    Button("Prüfen…") { openCheck(selection) }
                        .disabled(selection == nil || viewModel.isSaving)
                }
            }
        }
        .sheet(item: $checkSeries) { series in
            if let checkViewModel {
                CheckSheet(series: series, viewModel: checkViewModel, storage: viewModel)
            }
        }
    }

    private func openCheck(_ id: BrickStoreSQLite.Series.ID?) {
        guard let series = viewModel.series.first(where: { $0.id == id }) else { return }
        checkViewModel = CheckViewModel(profile: profile)
        checkSeries = series
    }
}

extension BrickStoreSQLite.Series: Identifiable {}
