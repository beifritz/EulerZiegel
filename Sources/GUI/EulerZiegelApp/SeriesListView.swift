import SwiftUI

/// Zeigt die Abdeckung und den Prüfstand der Reihen einer gewählten SQLite-Ablage.
struct SeriesListView: View {
    let viewModel: StoreViewModel

    var body: some View {
        StoreView(title: "Reihen", viewModel: viewModel) {
            if viewModel.series.isEmpty {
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
    }
}

extension BrickStoreSQLite.Series: Identifiable {}
