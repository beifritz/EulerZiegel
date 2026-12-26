import AppKit
import SwiftUI
import EulerZiegelCore

/// Zeigt die Abdeckung und den Prüfstand der Reihen einer gewählten SQLite-Ablage.
///
/// „Prüfen…“ wechselt zur gewählten Reihe im Prüfmodus, „Fortsetzen…“ übernimmt ihr
/// Grundprofil in den Scan. Der Start erfolgt dort. Unter der Tabelle stehen die
/// Vollständigkeitskarte und die Lücken der gewählten Reihe.
struct SeriesListView: View {
    let viewModel: StoreViewModel
    let scan: ScanViewModel
    let openCheck: (SQLiteStore.Series) -> Void
    /// Übernimmt die Reihe in den Scan wie `eulerziegel --continue`.
    var continueScan: (SQLiteStore.Series) -> Void = { _ in }
    /// Übernimmt die Lücken der Reihe als Auswahl in den Scan.
    var continueGaps: (SQLiteStore.Series, [ClosedRange<EulerZiegelCore.Edge>]) -> Void = { _, _ in }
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
                        TableColumn("Abgedeckt") { row in
                            Text(row.edges, format: .number)
                                .help(Text("\(row.maximumEdgeShare, format: .percent.precision(.significantDigits(1...2))) der Kantengrenze \(EulerCore.maximumEdge, format: .number)"))
                        }
                        TableColumn("Lücken") { Text($0.gaps, format: .number) }
                        TableColumn("Offen") { Text($0.openEdges, format: .number) }
                        TableColumn("Ziegel") { Text($0.bricks, format: .number) }
                        // Prüfstand; `Group`, weil eine Tabelle ohne Gruppen höchstens zehn Spalten fasst.
                        Group {
                            TableColumn("Nur selbst") { (row: SQLiteStore.Series) in Text(row.selfCheckedEdges, format: .number) }
                            TableColumn("Unabhängig") { (row: SQLiteStore.Series) in Text(row.independentEdges, format: .number) }
                            TableColumn("Referenz") { (row: SQLiteStore.Series) in Text(row.referenceEdges, format: .number) }
                            TableColumn("Extern") { (row: SQLiteStore.Series) in Text(row.externalEdges, format: .number) }
                            TableColumn("Abweichend") { (row: SQLiteStore.Series) in Text(row.mismatchedEdges, format: .number) }
                        }
                    }
                    .contextMenu(forSelectionType: SQLiteStore.Series.ID.self) { ids in
                        continueButton(ids.count == 1 ? ids.first : nil)
                        checkButton(ids.count == 1 ? ids.first : nil)
                    }
                    if let series = viewModel.series.first(where: { $0.id == selection }) {
                        CoverageMapView(viewModel: viewModel, series: series)
                        if series.damagedRanges > 0 {
                            Label("Prüfsumme falsch in \(series.damagedRanges) Bereichen: Funde fehlen oder wurden außerhalb der Anwendung geändert",
                                  systemImage: "exclamationmark.triangle")
                                .foregroundStyle(.red)
                        }
                    }
                    HStack(alignment: .top) {
                        if let series = viewModel.series.first(where: { $0.id == selection }) {
                            SeriesGapsView(viewModel: viewModel, series: series,
                                           canAdopt: !scan.isScanning && viewModel.check?.viewModel.isRunning != true) {
                                continueGaps(series, $0)
                            }
                        }
                        Spacer()
                        continueButton(selection)
                        checkButton(selection)
                    }
                }
            }
        }
    }

    private func continueButton(_ id: SQLiteStore.Series.ID?) -> some View {
        let series = viewModel.series.first { $0.id == id && $0.ranges > 0 }
        return Button("Fortsetzen…") {
            if let series { continueScan(series) }
        }
        .help("Grundprofil der Reihe in den Scan übernehmen; der Scan rechnet nur die Lücken")
        .disabled(series == nil || scan.isScanning || viewModel.check?.viewModel.isRunning == true)
    }

    private func checkButton(_ id: SQLiteStore.Series.ID?) -> some View {
        let series = viewModel.series.first { $0.id == id && $0.ranges > 0 }
        return Button("Prüfen…") {
            if let series { openCheck(series) }
        }
        .disabled(series == nil || scan.isScanning || (viewModel.isSaving && series != viewModel.check?.series))
    }
}

/// Lücken einer Reihe bis zu ihrer größten Kante im Format von `--ranges`.
///
/// Zeigt höchstens `shown` Lücken; „Kopieren“ und „Übernehmen…“ nehmen immer die vollständige
/// Liste, „Übernehmen…“ als Auswahl ins Profil des Scans.
private struct SeriesGapsView: View {
    let viewModel: StoreViewModel
    let series: SQLiteStore.Series
    let canAdopt: Bool
    let adopt: ([ClosedRange<EulerZiegelCore.Edge>]) -> Void
    private let shown = 20
    @State private var gaps: [ClosedRange<EulerZiegelCore.Edge>]?

    private static func text(_ gaps: some Collection<ClosedRange<EulerZiegelCore.Edge>>) -> String {
        RunProfile.EdgeRangeListFormat().format(gaps.map { .init(start: $0.lowerBound, end: $0.upperBound) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let gaps {
                if gaps.isEmpty {
                    Text("Keine Lücken bis zur größten Kante").foregroundStyle(.secondary)
                } else {
                    HStack {
                        Text("Lücken: \(gaps.count, format: .number) (\(series.openEdges, format: .number) Kanten offen)")
                        Button("Kopieren", systemImage: "doc.on.doc") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(Self.text(gaps), forType: .string)
                        }
                        .help("Alle Lücken im Format von --ranges kopieren")
                        Button("Übernehmen…") { adopt(gaps) }
                            .help("Grundprofil der Reihe mit den Lücken als Auswahl in den Scan übernehmen")
                            .disabled(!canAdopt)
                    }
                    Text(Self.text(gaps.prefix(shown)) + (gaps.count > shown ? ", …" : ""))
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .lineLimit(3)
                }
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Neu lesen bei anderer Reihe oder geändertem Bestand.
        .task(id: series) {
            gaps = nil
            gaps = try? await viewModel.gaps(series: series)
        }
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
