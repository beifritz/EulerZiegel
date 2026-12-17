import SwiftUI

/// Kennzahlen der geöffneten Ablage über alle Ergebnisreihen hinweg.
struct StatsView: View {
    let viewModel: StoreViewModel

    var body: some View {
        StoreView(title: "DB-Stats", viewModel: viewModel) {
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
                    LabeledContent("Übereinstimmende Prüfbereiche", value: viewModel.checkedRangeCount, format: .number)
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

#Preview("DB-Stats ohne Datenbank") {
    StatsView(viewModel: StoreViewModel())
        .frame(width: 800, height: 500)
}
