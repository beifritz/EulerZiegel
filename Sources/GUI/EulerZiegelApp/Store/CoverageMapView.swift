import SwiftUI
import EulerZiegelCore

/// Vollständigkeitskarte einer Reihe: ein Balken über der größten Kante `a` von der Untergrenze
/// bis zur größten gesicherten Kante, eingefärbt nach Prüfstand (`SQLiteStore.coverageMap`).
///
/// Jedes Stück erhält mindestens einen Bildpunkt, damit auch kurze Lücken und Abweichungen
/// sichtbar bleiben. Die Legende nennt die Kanten je Prüfstand.
struct CoverageMapView: View {
    let viewModel: StoreViewModel
    let series: SQLiteStore.Series
    @State private var segments: [SQLiteStore.CoverageSegment]?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let segments, let first = segments.first, let last = segments.last {
                CoverageBar(segments: segments, edges: first.edges.lowerBound...last.edges.upperBound)
                    .frame(height: 14)
                HStack {
                    Text(first.edges.lowerBound, format: .number)
                    Spacer()
                    Text(last.edges.upperBound, format: .number)
                }
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                CoverageLegend(segments: segments)
            } else if segments != nil {
                Text("Keine gesicherten Bereiche").foregroundStyle(.secondary)
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Vollständigkeitskarte")
        // Neu lesen bei anderer Reihe oder geändertem Bestand.
        .task(id: series) {
            segments = nil
            segments = (try? await viewModel.coverageMap(series: series)) ?? []
        }
    }
}

extension SQLiteStore.CoverageState {
    /// Bezeichnung in Legende und Hilfe, wie die Spalten der Reihentabelle.
    var title: LocalizedStringKey {
        switch self {
        case .gap: "Lücke"
        case .unchecked: "Ungeprüft"
        case .selfChecked: "Nur selbst"
        case .independent: "Unabhängig"
        case .reference: "Referenz"
        case .external: "Extern"
        case .mismatched: "Abweichend"
        }
    }

    var color: Color {
        switch self {
        case .gap: Color.secondary.opacity(0.15)
        case .unchecked: Color.accentColor.opacity(0.35)
        case .selfChecked: Color.accentColor
        case .independent: Color.green.opacity(0.6)
        case .reference: Color.green
        case .external: Color.teal
        case .mismatched: Color.red
        }
    }
}

/// Zeichnet die Stücke linear über `edges`.
private struct CoverageBar: View {
    let segments: [SQLiteStore.CoverageSegment]
    let edges: ClosedRange<EulerZiegelCore.Edge>

    var body: some View {
        Canvas { context, size in
            let span = Double(edges.count)
            func x(_ edge: EulerZiegelCore.Edge) -> Double {
                Double(edge - edges.lowerBound) / span * size.width
            }
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(SQLiteStore.CoverageState.gap.color))
            for segment in segments where segment.state != .gap {
                let start = x(segment.edges.lowerBound)
                let width = max(x(segment.edges.upperBound + 1) - start, 1)
                context.fill(Path(CGRect(x: start, y: 0, width: width, height: size.height)), with: .color(segment.state.color))
            }
            // Lücken obenauf, damit sie bei vielen Bereichen nicht unter Nachbarn verschwinden.
            for segment in segments where segment.state == .gap {
                let start = x(segment.edges.lowerBound)
                let width = max(x(segment.edges.upperBound + 1) - start, 1)
                context.stroke(Path(CGRect(x: start, y: 0.5, width: width, height: size.height - 1)),
                               with: .color(.secondary), lineWidth: 1)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 3))
        .accessibilityHidden(true)
    }
}

/// Kanten je Prüfstand; Prüfstände ohne Kanten entfallen.
private struct CoverageLegend: View {
    let segments: [SQLiteStore.CoverageSegment]

    var body: some View {
        let counts = Dictionary(grouping: segments, by: \.state).mapValues { $0.reduce(0) { $0 + $1.edges.count } }
        HStack(spacing: 12) {
            ForEach(SQLiteStore.CoverageState.allCases, id: \.self) { state in
                if let count = counts[state] {
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(state.color)
                            .overlay(RoundedRectangle(cornerRadius: 2).stroke(state == .gap ? Color.secondary : .clear))
                            .frame(width: 10, height: 10)
                        Text(state.title)
                        Text(count, format: .number).monospacedDigit().foregroundStyle(.secondary)
                    }
                }
            }
        }
        .font(.caption)
    }
}
