import SwiftUI

/// Kennzahlen der geöffneten Ablage über alle Ergebnisreihen hinweg.
struct StatsView: View {
    let viewModel: StoreViewModel

    var body: some View {
        StoreView(title: "Statistik", viewModel: viewModel) {
            Form {
                Section("Datenbank") {
                    LabeledContent("Pfad", value: viewModel.storeURL?.path ?? "–")
                        .textSelection(.enabled)
                    LabeledContent("Schemaversion", value: SQLiteStore.schemaVersion, format: .number)
                }
                Section("Bestand") {
                    LabeledContent("Reihen", value: viewModel.series.count, format: .number)
                    LabeledContent("Verschiedene primitive Ziegel", value: viewModel.brickCount, format: .number)
                    LabeledContent("Läufe insgesamt", value: viewModel.runs.count, format: .number)
                    LabeledContent("Davon Prüfläufe", value: viewModel.checkRunCount, format: .number)
                    LabeledContent("Übereinstimmende Kanten", value: viewModel.checkedEdgeCount, format: .number)
                }
                Button("Neu laden") {
                    Task { try? await viewModel.reload() }
                }
                .disabled(viewModel.isSaving)
            }
            .formStyle(.grouped)
        }
    }
}

#Preview("Statistik ohne Ablage") {
    StatsView(viewModel: StoreViewModel())
        .frame(width: 800, height: 500)
}

#if DEBUG
#Preview("Statistik mit Beispieldaten") {
    @Previewable @State var model = StoreViewModel()
    StatsView(viewModel: model)
        .frame(width: 900, height: 560)
        .previewStore(model)
}
#endif
