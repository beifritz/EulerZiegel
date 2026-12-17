import SwiftUI

/// Zeigt die Abdeckung und den Prüfstand der Reihen einer gewählten SQLite-Ablage.
///
/// „Prüfen…“ öffnet für die gewählte Reihe einen Prüflauf; das Prüfverfahren startet mit
/// Suchweg und Add-ons des Scan-Profils und eigener automatischer Abstimmung.
struct SeriesListView: View {
    let viewModel: StoreViewModel
    /// Aktuelles Scan-Profil; belegt das Prüfverfahren beim Öffnen vor.
    let profile: RunProfile
    @State private var selection: SQLiteStore.Series.ID?
    /// Offener Prüflauf; Reihe und Modell in einem Wert, damit das Sheet beide zugleich erhält.
    @State private var check: CheckRequest?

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
                        TableColumn("Nur selbst") { Text($0.selfCheckedRanges, format: .number) }
                        TableColumn("Unabhängig") { Text($0.independentRanges, format: .number) }
                        TableColumn("Abweichend") { Text($0.mismatchedRanges, format: .number) }
                    }
                    .contextMenu(forSelectionType: SQLiteStore.Series.ID.self) { ids in
                        Button("Prüfen…") { openCheck(ids.first) }
                            .disabled(ids.count != 1 || viewModel.isSaving)
                    }
                    Button("Prüfen…") { openCheck(selection) }
                        .disabled(selection == nil || viewModel.isSaving)
                }
            }
        }
        .sheet(item: $check) { request in
            CheckSheet(series: request.series, viewModel: request.viewModel, storage: viewModel)
        }
    }

    private func openCheck(_ id: SQLiteStore.Series.ID?) {
        guard let series = viewModel.series.first(where: { $0.id == id }) else { return }
        check = CheckRequest(series: series, viewModel: CheckViewModel(profile: profile))
    }
}

/// Reihe und Modell eines geöffneten Prüf-Sheets.
struct CheckRequest: Identifiable {
    let series: SQLiteStore.Series
    let viewModel: CheckViewModel
    var id: ObjectIdentifier { ObjectIdentifier(viewModel) }
}

extension SQLiteStore.Series: Identifiable {}

#Preview("Reihen ohne Datenbank") {
    SeriesListView(viewModel: StoreViewModel(), profile: RunProfile())
        .frame(width: 800, height: 500)
}

#if DEBUG
#Preview("Reihen mit Beispieldaten") {
    @Previewable @State var model = StoreViewModel()
    SeriesListView(viewModel: model, profile: RunProfile())
        .frame(width: 900, height: 560)
        .previewStore(model)
}
#endif
