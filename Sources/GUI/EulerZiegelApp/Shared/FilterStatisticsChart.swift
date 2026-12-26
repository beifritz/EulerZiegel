import SwiftUI
import EulerZiegelCore

/// Filterstatistik als liegende Balken: ein Balken je Zähler in der Reihenfolge des Suchwegs,
/// Länge logarithmisch, weil Kandidaten und Treffer viele Zehnerpotenzen auseinanderliegen.
///
/// Zeilen und Bezeichnungen kommen aus `FilterStatisticsText.rows`, also aus den Filtergruppen
/// des Suchwegs; die Ansicht unterscheidet nicht nach Verfahren. Zähler mit 0 behalten ihre
/// Zeile, damit die Anordnung während des Laufs nicht springt. Gruppen mit Überschrift
/// beginnen mit einer eigenen Zeile.
///
/// Mit Würfelzahl steht oben „Würfel im Bereich“: alle Kombinationen a > b > c der gelieferten
/// Bereiche. Sie ist dann der volle Balken, und jede Zeile zeigt rechts ihr Verhältnis dazu.
struct FilterStatisticsChart: View {
    let rows: [FilterStatisticsText.Row]
    /// Würfel der gelieferten Bereiche; nil ohne Würfelbezug.
    var cubes: Double? = nil

    var body: some View {
        if rows.isEmpty {
            Text("keine Schritte")
                .foregroundStyle(.secondary)
        } else {
            let maximum = max(Double(rows.map(\.value).max() ?? 0), cubes ?? 0)
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 4) {
                if let cubes, cubes > 0 {
                    GridRow {
                        Text("Würfel im Bereich")
                        LogBar(fraction: 1, group: -1)
                            .frame(height: 10)
                        Text(cubes, format: .number.precision(.significantDigits(1...4)).notation(.compactName))
                            .monospacedDigit()
                            .gridColumnAlignment(.trailing)
                        Text(1.0, format: .percent)
                            .monospacedDigit()
                            .gridColumnAlignment(.trailing)
                    }
                    .help("Alle Kombinationen a > b > c der gelieferten Bereiche: der naive Suchraum. Seitenpaar-Wege zählen Paare; ihr Verhältnis vergleicht die Arbeit mit diesem Suchraum.")
                    .accessibilityElement(children: .combine)
                }
                ForEach(rows) { row in
                    if let title = row.groupTitle, row.id == rows.first(where: { $0.group == row.group })?.id {
                        GridRow {
                            Text(title)
                                .fontWeight(.medium)
                                .gridCellColumns(cubes == nil ? 3 : 4)
                        }
                    }
                    GridRow {
                        Text(row.label)
                            .foregroundStyle(.secondary)
                        LogBar(fraction: Self.fraction(row.value, of: maximum), group: row.group)
                            .frame(height: 10)
                        Text(Self.value(row))
                            .monospacedDigit()
                            .gridColumnAlignment(.trailing)
                        if cubes != nil {
                            Text(row.cubeShare.map(Self.cubeShare) ?? "–")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .font(.caption)
        }
    }

    /// Länge eines Balkens: log(1 + Wert) relativ zu log(1 + Maximum); 0 bleibt leer.
    /// - Parameters:
    ///   - value: Zählerstand.
    ///   - maximum: Größter Zählerstand der Ansicht.
    /// - Returns: Anteil zwischen 0 und 1.
    static func fraction(_ value: Int, of maximum: Double) -> Double {
        guard value > 0, maximum > 0 else { return 0 }
        return min(log1p(Double(value)) / log1p(maximum), 1)
    }

    /// Verhältnis zu allen Würfeln mit drei gültigen Stellen, z. B. „0,251 %“ oder „0,000012 %“.
    private static func cubeShare(_ share: Double) -> String {
        share.formatted(.percent.precision(.significantDigits(1...3)))
    }

    /// Wert mit Anteil, z. B. „40 (25 %)“.
    private static func value(_ row: FilterStatisticsText.Row) -> String {
        let value = row.value.formatted(.number)
        guard let share = row.share else { return value }
        return "\(value) (\(share.formatted(.percent.precision(.fractionLength(0)))))"
    }
}

/// Balken in voller Spaltenbreite; die Farbe wechselt je Gruppe, grau für die Würfelzeile (Gruppe −1).
private struct LogBar: View {
    let fraction: Double
    let group: Int

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(group < 0 ? Color.secondary : group.isMultiple(of: 2) ? Color.accentColor : Color.teal)
                    .frame(width: geometry.size.width * fraction)
            }
        }
        .frame(minWidth: 120)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Brute Force SidePairs") {
    var statistics = EulerCore.FilterStatistics()
    statistics.candidates = 4_800_000_000
    statistics.lowerBoundRejected = 1_200_000_000
    statistics.parityRejected = 1_800_000_000
    statistics.squareChecks = 1_400_000_000
    statistics.hits = 182_000
    statistics.pairChecks = 9_300_000
    statistics.pairHits = 120
    statistics.primitiveSavedPairChecks = 2_100_000
    statistics.nonPrimitiveHits = 14
    let path = EulerCore.Path.find(algorithm: .bruteForce, mode: .sidePairs)
    let cubes = FilterStatisticsText.cubes(in: 1...100_000, minimum: 1)
    return FilterStatisticsChart(rows: path.map { FilterStatisticsText.rows(statistics, for: $0, cubes: cubes) } ?? [], cubes: cubes)
        .padding()
        .frame(width: 560)
}
#endif
