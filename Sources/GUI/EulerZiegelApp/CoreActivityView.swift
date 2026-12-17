import SwiftUI
import EulerZiegelCore

/// Gemeinsamer Arbeitsstand für Scan und Prüfung.
struct CoreActivityView: View {
    let snapshot: EulerCore.Progress.Snapshot?
    let path: EulerCore.Path?
    let isRunning: Bool
    let elapsed: Duration?
    let brickCount: Int
    let tripletCount: Int?
    let filterStatistics: EulerCore.FilterStatistics?
    let activeCount: Int
    var onStop: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Phase").foregroundStyle(.secondary)
                Text("Vorbereitung").help(path?.preparationPhase ?? "")
                phaseIcon(done: snapshot?.isPreparing == false, active: snapshot?.isPreparing == true)
                Text("Suche").help(path?.searchPhase ?? "")
                phaseIcon(done: snapshot.map { !$0.isPreparing && $0.completedRanges == $0.totalRanges } == true,
                          active: snapshot?.isPreparing == false)
                Spacer()
                Text(elapsed?.formatted(RunDurationFormat.style) ?? "–")
            }
            HStack {
                Text("Fortschritt")
                ProgressView(value: snapshot?.searchFraction ?? 0)
                    .progressViewStyle(.linear)
                Text(snapshot?.searchFraction.formatted(.percent.precision(.fractionLength(0))) ?? "–")
            }
            Divider()
            HStack {
                Text("Bereiche").fixedSize()
                if let snapshot {
                    if snapshot.totalRanges < 80 {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 9), spacing: 4)],
                                  alignment: .leading, spacing: 4) {
                            ForEach(0..<snapshot.totalRanges, id: \.self) { index in
                                let done = index < snapshot.completedRanges
                                let active = isRunning && index < snapshot.completedRanges + activeCount
                                Circle()
                                    .strokeBorder(.secondary, lineWidth: done || active ? 0 : 1)
                                    .background(Circle().fill(Color.accentColor.opacity(done ? 1 : active ? 0.4 : 0)))
                                    .frame(width: 9, height: 9)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHidden(true)
                    } else {
                        Spacer(minLength: 0)
                    }
                    Text("\(snapshot.completedRanges) / \(snapshot.totalRanges)")
                        .fixedSize()
                        .accessibilityValue("\(snapshot.completedRanges) von \(snapshot.totalRanges) erledigt, \(isRunning ? activeCount : 0) in Arbeit")
                } else {
                    Spacer()
                    Text("–")
                }
            }
            Divider()
            Grid(alignment: .leading, horizontalSpacing: 12) {
                GridRow {
                    Text("Ziegel").frame(maxWidth: .infinity, alignment: .leading)
                    Text(brickCount, format: .number).gridColumnAlignment(.trailing)
                    Text("Tripel").frame(maxWidth: .infinity, alignment: .leading)
                    Text(tripletCount?.formatted() ?? "–").gridColumnAlignment(.trailing)
                }
                if let filterStatistics, let path {
                    AlgoStatsView(path: path, statistics: filterStatistics)
                }
            }
            if isRunning, let onStop {
                Divider()
                Button("Stop", action: onStop)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .monospacedDigit()
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func phaseIcon(done: Bool, active: Bool) -> some View {
        let running = active && isRunning
        return Image(systemName: done ? "checkmark" : running ? "arrow.triangle.2.circlepath" : "minus")
            .foregroundStyle(done || running ? Color.accentColor : .secondary)
            .accessibilityLabel(done ? Text("Fertig") : running ? Text("Läuft") : Text("Nicht abgeschlossen"))
    }
}

/// Die vom Suchweg angebotenen Zähler bestimmen die sichtbaren Statistikzeilen.
private struct AlgoStatsView: View {
    let path: EulerCore.Path
    let statistics: EulerCore.FilterStatistics

    var body: some View {
        let fields = path.filterGroups.flatMap(\.counters).map(\.field)
        if fields.contains(\.scales) {
            GridRow {
                Text("Skalierungen")
                Text(statistics.scales, format: .number)
                Text("Partner")
                Text(statistics.partners, format: .number)
            }
            GridRow {
                Text("Paarprüfungen")
                Text(statistics.pairChecks, format: .number)
                Text("Paar-Hits")
                Text(statistics.pairHits, format: .number)
            }
        } else if fields.contains(\.candidates) {
            GridRow {
                Text("Kandidaten")
                Text(statistics.candidates, format: .number)
                Text("Paritätsfilter")
                Text(statistics.parityRejected, format: .number)
            }
            GridRow {
                Text("Quadratprüfungen")
                Text(statistics.squareChecks, format: .number)
                Text("Treffer")
                Text(statistics.hits, format: .number)
            }
        }
    }
}

#Preview("Suchwege") {
    VStack(spacing: 24) {
        ForEach(EulerCore.Algorithm.allCases, id: \.self) { algorithm in
            if let configuration = try? EulerCore.Configuration(from: 1, to: 7900, algorithm: algorithm, rangeSize: 100) {
                CoreActivityView(snapshot: EulerCore.Progress(configuration: configuration).snapshot(),
                                 path: configuration.path, isRunning: true, elapsed: .seconds(42),
                                 brickCount: 1204, tripletCount: nil, filterStatistics: .init(),
                                 activeCount: 0, onStop: {})
            }
        }
    }
    .padding()
    .frame(width: 480)
}
