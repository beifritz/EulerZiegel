import SwiftUI
import EulerZiegelCore

/// Breite der Beschriftungsspalte; Phasenraster und Ergebniszeilen teilen sie.
private let runActivityLabelWidth: CGFloat = 130

/// Arbeitsstand eines Laufs mit festen Plätzen für Scan und Prüfung.
///
/// Oben ein Raster je Phase (Vorbereitung, Suche) mit Status, Fortschritt, Dauer und Anteil
/// an der Core-Laufzeit, darunter Batches und Laufzeit, dann der Ergebnisblock des Aufrufers
/// aus `RunActivityRow`s. Unbekannte Werte zeigen „–“, damit beim Laufen nichts springt.
struct RunActivityView<Result: View>: View {
    /// Im Scan nimmt die Fortschrittsspalte die verfügbare Breite ein.
    var expandsProgress = false
    /// Momentaufnahme des Core; nil ohne Fortschritts-Add-on oder vor dem ersten Lauf.
    let snapshot: EulerCore.Progress.Snapshot?
    /// Suchweg des Laufs; liefert die Phasennamen.
    let path: EulerCore.Path?
    let isRunning: Bool
    /// Laufzeit des Aufrufers; nil vor dem ersten Lauf.
    let elapsed: Duration?
    /// Ergebniszeilen aus `RunActivityRow`.
    @ViewBuilder let result: () -> Result

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            phases
            Divider()
            result()
        }
        .monospacedDigit()
        .textSelection(.enabled)
    }

    private var phases: some View {
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
            GridRow {
                Text("Phase")
                    .frame(width: runActivityLabelWidth, alignment: .leading)
                // Platz für den längsten Status („nicht abgeschlossen“), damit nichts springt.
                Text("Status")
                    .frame(minWidth: 150, alignment: .leading)
                Text("Fortschritt")
                Text("Dauer").gridColumnAlignment(.trailing)
                Text("Anteil").gridColumnAlignment(.trailing)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            Divider()
            GridRow {
                Text("Vorbereitung").help(path?.preparationPhase ?? "")
                Text(preparationStatus)
                Text("–").foregroundStyle(.secondary)
                Text(duration(snapshot?.preparationDuration))
                Text(share(snapshot?.preparationDuration))
            }
            GridRow {
                Text("Suche").help(path?.searchPhase ?? "")
                Text(searchStatus)
                HStack {
                    ProgressView(value: snapshot?.searchFraction ?? 0)
                        .progressViewStyle(.linear)
                        .frame(minWidth: 100, idealWidth: 160, maxWidth: expandsProgress ? .infinity : 160)
                    Text(percent(snapshot.map(\.searchFraction)))
                        .frame(width: 44, alignment: .trailing)
                }
                Text(duration(snapshot?.searchDuration))
                Text(share(snapshot?.searchDuration))
            }
            Divider()
            GridRow {
                Text("Batches")
                Text(snapshot.map { "\($0.completedRanges.formatted()) / \($0.totalRanges.formatted())" } ?? "–")
                    .gridCellColumns(2)
            }
            GridRow {
                Text("Laufzeit")
                Text(duration(elapsed))
                    .gridCellColumns(2)
            }
        }
        // Im Prüf-Sheet behält das Raster seine kompakte Eigenbreite.
        .fixedSize(horizontal: !expandsProgress, vertical: false)
    }

    private var preparationStatus: String {
        guard let snapshot else { return isRunning ? "läuft" : "–" }
        if !snapshot.isPreparing { return "fertig" }
        return isRunning ? "läuft" : "nicht abgeschlossen"
    }

    private var searchStatus: String {
        guard let snapshot else { return isRunning ? "läuft" : "–" }
        if snapshot.isPreparing { return isRunning ? "wartet" : "–" }
        if isRunning { return "läuft" }
        return snapshot.completedRanges == snapshot.totalRanges ? "fertig" : "unvollständig"
    }

    private func duration(_ value: Duration?) -> String {
        value.map { $0.formatted(RunDurationFormat.style) } ?? "–"
    }

    private func share(_ value: Duration?) -> String {
        guard let value, let total = snapshot?.elapsed, total > .zero else { return "–" }
        return percent(value / total)
    }

    private func percent(_ value: Double?) -> String {
        value.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "–"
    }
}

/// Ergebniszeile unter dem Phasenraster; lange Werte (Filterstatistik) brechen um.
struct RunActivityRow: View {
    let label: LocalizedStringKey
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Text(label)
                .frame(width: runActivityLabelWidth, alignment: .leading)
            Text(value)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}


#Preview("Aktivität ohne Lauf") {
    RunActivityView(snapshot: nil, path: nil, isRunning: false, elapsed: nil) {
        RunActivityRow(label: "Ziegel", value: "–")
        RunActivityRow(label: "Tripel", value: "–")
    }
    .padding()
}

#Preview("Aktivität läuft") {
    RunActivityView(snapshot: nil, path: nil, isRunning: true, elapsed: .seconds(12)) {
        RunActivityRow(label: "Ziegel", value: 704.formatted())
        RunActivityRow(label: "Filter", value: "Kandidaten 1.234.567, Treffer 704 – lange Werte brechen um")
    }
    .padding()
}
