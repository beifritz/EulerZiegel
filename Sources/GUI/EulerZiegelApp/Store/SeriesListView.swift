import SwiftUI

/// Zeigt die Abdeckung und den Prüfstand der Reihen einer gewählten SQLite-Ablage.
///
/// „Prüfen…“ wechselt zur gewählten Reihe im Prüfmodus. Der Start erfolgt dort.
struct SeriesListView: View {
    let viewModel: StoreViewModel
    let scan: ScanViewModel
    let openCheck: (SQLiteStore.Series) -> Void
    @State private var selection: SQLiteStore.Series.ID?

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
                        // Untergrenze der kleinsten Kante c; im Reihennamen als „ab …“ enthalten.
                        TableColumn("Kleinste Kante ab") { Text($0.lowerEdge, format: .number) }
                        TableColumn("Größte Kante") { row in
                            if let edge = row.upperEdge {
                                Text(edge, format: .number)
                            } else {
                                Text("–")
                            }
                        }
                        TableColumn("Ziegel") { Text($0.bricks, format: .number) }
                        TableColumn("Nur selbst") { Text($0.selfCheckedRanges, format: .number) }
                        TableColumn("Unabhängig") { Text($0.independentRanges, format: .number) }
                        TableColumn("Abweichend") { Text($0.mismatchedRanges, format: .number) }
                    }
                    .contextMenu(forSelectionType: SQLiteStore.Series.ID.self) { ids in
                        checkButton(ids.count == 1 ? ids.first : nil)
                    }
                    checkButton(selection)
                }
            }
        }
    }

    private func checkButton(_ id: SQLiteStore.Series.ID?) -> some View {
        let series = viewModel.series.first { $0.id == id && $0.ranges > 0 }
        return Button("Prüfen…") {
            if let series { openCheck(series) }
        }
        .disabled(series == nil || scan.isScanning || scan.calibration.isMeasuring || (viewModel.isSaving && series != viewModel.check?.series))
    }
}

extension SQLiteStore.Series: Identifiable {}

#Preview("Reihen ohne Ablage") {
    SeriesListView(viewModel: StoreViewModel(), scan: ScanViewModel()) { _ in }
        .frame(width: 800, height: 500)
}

#if DEBUG
#Preview("Reihen mit Beispieldaten") {
    @Previewable @State var model = StoreViewModel()
    SeriesListView(viewModel: model, scan: ScanViewModel()) { _ in }
        .frame(width: 900, height: 560)
        .previewStore(model)
}
#endif
