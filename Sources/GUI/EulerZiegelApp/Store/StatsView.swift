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
                if !viewModel.series.isEmpty {
                    CountSeriesSection(viewModel: viewModel)
                }
            }
            .formStyle(.grouped)
        }
    }
}

/// Zählreihe einer wählbaren Reihe: primitive Ziegel mit größter Kante `a ≤ X` bis zur
/// vollständigen Grenze, wie `eulerziegel --count`.
private struct CountSeriesSection: View {
    let viewModel: StoreViewModel
    @State private var selectedSeries: SQLiteStore.Series.ID?
    @State private var counts: SQLiteStore.CountSeries?

    var body: some View {
        let series = viewModel.series.first { $0.id == selectedSeries } ?? viewModel.series[0]
        Section {
            Picker("Reihe", selection: Binding(get: { series.id }, set: { selectedSeries = $0 })) {
                ForEach(viewModel.series) { item in
                    Text(verbatim: item.name).tag(item.id)
                }
            }
            if let counts {
                LabeledContent("Vollständig bis", value: counts.complete.map { $0.formatted() } ?? "–")
                    .help("Lückenlos ab der Untergrenze abgedeckt; dahinter wird nicht gezählt")
                if series.lowerEdge > 1 {
                    Text("Untergrenze \(series.lowerEdge.formatted()): gezählt werden nur Ziegel mit c ≥ \(series.lowerEdge.formatted()).")
                        .foregroundStyle(.secondary)
                }
                if counts.points.isEmpty {
                    Text("Keine Zählreihe: Die Reihe ist ab ihrer Untergrenze nicht abgedeckt.")
                        .foregroundStyle(.secondary)
                }
                ForEach(counts.points, id: \.edge) { point in
                    LabeledContent("a ≤ \(point.edge.formatted())", value: point.count, format: .number)
                        .monospacedDigit()
                }
            } else {
                ProgressView().controlSize(.small)
            }
        } header: {
            Text("Zählreihe")
        } footer: {
            Text("Anzahl primitiver Ziegel mit größter Kante a ≤ X, wie eulerziegel --count.")
                .foregroundStyle(.secondary)
        }
        // Neu lesen bei anderer Reihe oder geändertem Bestand.
        .task(id: [series.id, viewModel.revision]) {
            do {
                let result = try await viewModel.countSeries(series: series)
                guard !Task.isCancelled else { return }
                counts = result
            } catch {
                if !Task.isCancelled { viewModel.errorMessage = error.localizedDescription }
            }
        }
        .onChange(of: series.id) { counts = nil }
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
