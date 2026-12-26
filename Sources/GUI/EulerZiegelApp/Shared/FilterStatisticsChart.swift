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
/// Mit Kombinationszahl steht oben „Kantenkombinationen im Bereich“: alle a > b > c der gelieferten
/// Bereiche. Sie ist dann der volle Balken, und jede Zeile zeigt rechts ihr Verhältnis dazu.
/// Darüber teilt ein gestapelter Balken wie die Speicheranzeige von macOS alle
/// Kantenkombinationen nach ihrem Schicksal auf (gewichtete Filterstatistik).
struct FilterStatisticsChart: View {
    let rows: [FilterStatisticsText.Row]
    /// Kantenkombinationen der gelieferten Bereiche; nil ohne Kombinationsbezug.
    var combinations: Double? = nil
    /// Abschnitte aus `FilterStatisticsText.combinationSegments`; leer ohne Kombinationsbezug.
    var segments: [FilterStatisticsText.CombinationSegment] = []

    var body: some View {
        if rows.isEmpty {
            Text("keine Schritte")
                .foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                if !segments.isEmpty {
                    CombinationBar(segments: segments)
                }
                counters
            }
        }
    }

    /// Zähler des Suchwegs als logarithmische Balken.
    private var counters: some View {
        Group {
            let maximum = max(Double(rows.map(\.value).max() ?? 0), combinations ?? 0)
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 4) {
                if let combinations, combinations > 0 {
                    GridRow {
                        Text("Kantenkombinationen im Bereich")
                        LogBar(fraction: 1, group: -1)
                            .frame(height: 10)
                        Text(combinations, format: .number.precision(.significantDigits(1...4)).notation(.compactName))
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
                                .gridCellColumns(combinations == nil ? 3 : 4)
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
                        if combinations != nil {
                            Text(row.combinationShare.map(Self.combinationShare) ?? "–")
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

    /// Verhältnis zu allen Kantenkombinationen mit drei gültigen Stellen, z. B. „0,251 %“ oder „0,000012 %“.
    private static func combinationShare(_ share: Double) -> String {
        share.formatted(.percent.precision(.significantDigits(1...3)))
    }

    /// Wert mit Anteil, z. B. „40 (25 %)“.
    private static func value(_ row: FilterStatisticsText.Row) -> String {
        let value = row.value.formatted(.number)
        guard let share = row.share else { return value }
        return "\(value) (\(share.formatted(.percent.precision(.fractionLength(0)))))"
    }
}

/// Gestapelter Balken über alle Kantenkombinationen wie die Speicheranzeige von macOS:
/// ein Abschnitt je Schicksal in fester Reihenfolge, der Rest „nicht angefasst“ grau.
/// Darunter Legende mit genauen Zahlen und Anteilen; sehr kleine Abschnitte wie die Ziegel
/// sind im Balken unsichtbar und nur in der Liste lesbar.
private struct CombinationBar: View {
    let segments: [FilterStatisticsText.CombinationSegment]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geometry in
                HStack(spacing: 1) {
                    ForEach(segments) { segment in
                        Rectangle()
                            .fill(segment.kind.color)
                            .frame(width: max(geometry.size.width * segment.share - 1, 0))
                    }
                }
            }
            .frame(height: 14)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .accessibilityHidden(true)
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 2) {
                ForEach(segments) { segment in
                    GridRow {
                        Circle()
                            .fill(segment.kind.color)
                            .frame(width: 8, height: 8)
                            .accessibilityHidden(true)
                        Text(segment.kind.label)
                        Text(segment.value, format: .number.precision(.fractionLength(0)))
                            .monospacedDigit()
                            .gridColumnAlignment(.trailing)
                        Text(segment.share, format: .percent.precision(.significantDigits(1...3)))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .gridColumnAlignment(.trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .font(.caption)
        }
        .help("Alle Kantenkombinationen a > b > c nach ihrem Schicksal: Ein Filter verwirft mit einem gescheiterten Paar (a, b) alle c darunter. Seitenpaar-Wege kombinieren nur eingetragene Partner; der Rest bleibt unangefasst.")
    }
}

private extension FilterStatisticsText.CombinationSegment.Kind {
    /// Farbe des Abschnitts; grau für den unangefassten Rest.
    var color: Color {
        switch self {
        case .lowerBound: .indigo
        case .parity: .blue
        case .residue: .teal
        case .square: .orange
        case .primitive: .purple
        case .pairCheck: .yellow
        case .savedPairCheck: .mint
        case .nonPrimitive: .pink
        case .brick: .green
        case .untouched: Color.secondary.opacity(0.3)
        }
    }
}

/// Balken in voller Spaltenbreite; die Farbe wechselt je Gruppe, grau für die Kombinationszeile (Gruppe −1).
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
    statistics.lowerBoundCombinations = 2.1e13
    statistics.parityCombinations = 4.0e13
    statistics.residueCombinations = 3.5e13
    statistics.squareCombinations = 4.5e13
    statistics.primitiveCombinations = 2.0e13
    let path = EulerCore.Path.find(algorithm: .bruteForce, mode: .sidePairs)
    let combinations = FilterStatisticsText.combinations(in: 1...100_000, minimum: 1)
    return FilterStatisticsChart(rows: path.map { FilterStatisticsText.rows(statistics, for: $0, combinations: combinations) } ?? [], combinations: combinations,
                                 segments: FilterStatisticsText.combinationSegments(statistics, combinations: combinations))
        .padding()
        .frame(width: 560)
}
#endif
