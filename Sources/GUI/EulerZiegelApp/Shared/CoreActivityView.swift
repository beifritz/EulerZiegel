import SwiftUI
import EulerZiegelCore

/// Gemeinsamer Arbeitsstand für Scan und Prüfung.
///
/// Oben stehen Zustand, Fortschritt, Restzeit, Funde, Sicherungsstand und Pakete;
/// Phasen, Fachzähler und Laufzeitanalyse liegen unter „Details“.
struct CoreActivityView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("activityDetailsExpanded") private var detailsExpanded = false
    let snapshot: EulerCore.Progress.Snapshot?
    let path: EulerCore.Path?
    var targetSeconds: Int = 30
    let isRunning: Bool
    var state: EulerCore.RunControl.State? = nil
    let brickCount: Int
    let tripletCount: Int?
    let filterStatistics: EulerCore.FilterStatistics?
    let activeCount: Int
    /// Eine Prüfung bestätigt einen Bestandsbereich erst nach seinem letzten Paket.
    var checkProgress: (completed: Int, total: Int)? = nil
    /// Sicherungsstand; nil ohne Ablage.
    var saving: SaveStatus? = nil

    private var paused: Bool { state == .paused }

    var body: some View {
        let analysis = snapshot.flatMap { RunAnalysis($0, targetSeconds: targetSeconds) }
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                stateLabel
                ProgressView(value: snapshot?.searchFraction ?? 0)
                    .progressViewStyle(.linear)
                Text(snapshot?.searchFraction.formatted(.percent.precision(.fractionLength(0))) ?? "–")
                if isRunning, let remaining = analysis?.remainingText {
                    Text("noch ca. \(remaining)").foregroundStyle(.secondary).fixedSize()
                }
            }
            HStack(spacing: 6) {
                Text("Ziegel").foregroundStyle(.secondary)
                Text(brickCount, format: .number)
                if let saving {
                    Text(verbatim: "·").foregroundStyle(.secondary)
                    if let saved = saving.lastSaved {
                        Text("gesichert \(saved, format: .dateTime.hour().minute().second())")
                    } else {
                        Text("noch nicht gesichert")
                    }
                    if saving.openEdges > 0 {
                        Text(verbatim: "·").foregroundStyle(.secondary)
                        Text("offen \(saving.openEdges.formatted(.number)) Kanten")
                    }
                }
                Spacer()
            }
            .help(saving == nil ? "" : "Berechnete Ergebnisse sichert die Ablage spätestens nach 10 s, bei Pause und am Ende.")
            HStack {
                Text(checkProgress == nil ? "Pakete" : "Geprüfte Bereiche").fixedSize()
                if let counts = checkProgress ?? snapshot.map({ (completed: $0.completedRanges, total: $0.totalRanges) }) {
                    RangeDots(completed: counts.completed, active: isRunning ? activeCount : 0, total: counts.total)
                    Text("\(counts.completed) / \(counts.total)")
                        .fixedSize()
                        .accessibilityValue("\(counts.completed) von \(counts.total) erledigt, \(isRunning ? activeCount : 0) in Arbeit")
                } else {
                    Spacer()
                    Text("–")
                }
            }
            if isRunning, let snapshot, snapshot.totalRanges > 1, !snapshot.isPreparing {
                Divider()
                PackageProgress(snapshot: snapshot)
            }
            DisclosureGroup("Details", isExpanded: $detailsExpanded) {
                details(analysis)
            }
        }
        .monospacedDigit()
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Zustand des Laufs mit dem Symbol der laufenden Phase.
    private var stateLabel: some View {
        let title: LocalizedStringKey = switch (isRunning, state) {
        case (true, .paused): "Pausiert"
        case (true, .requested): "Pause angefordert"
        case (true, _): snapshot?.isPreparing == false ? "Läuft" : "Vorbereitung"
        case (false, _): snapshot?.hasEnded == true ? "Beendet" : "Bereit"
        }
        return HStack(spacing: 4) {
            phaseIcon(done: !isRunning && snapshot?.hasEnded == true, active: isRunning)
            Text(title).fontWeight(.medium)
        }
        .fixedSize()
    }

    /// Phasen, Fachzähler und Laufzeitanalyse.
    private func details(_ analysis: RunAnalysis?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Phase").foregroundStyle(.secondary)
                Text("Vorbereitung").help(path?.preparationPhase ?? "")
                phaseIcon(done: snapshot?.isPreparing == false, active: snapshot?.isPreparing == true)
                Text("Suche").help(path?.searchPhase ?? "")
                phaseIcon(done: snapshot.map { !$0.isPreparing && $0.completedRanges == $0.totalRanges } == true,
                          active: snapshot?.isPreparing == false)
                Spacer()
            }
            HStack(alignment: .top, spacing: 24) {
                counters
                if let analysis {
                    Text("\(analysis.rateText) Kanten/s")
                        .foregroundStyle(.secondary)
                        .help("Abgeschlossene Kanten je Sekunde seit Beginn der Suche")
                }
            }
            if let analysis {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Laufzeitanalyse")
                    Text(analysis.measurements)
                    Text(analysis.recommendation)
                        .help("Nur für eine Wiederholung der Auswahl. Der laufende Scan bleibt unverändert.")
                    if let last = analysis.lastComparison { Text(last) }
                    if let comparison = analysis.comparison {
                        Text(comparison)
                            .help("Summe der absoluten Zeitfehler geteilt durch die Dauer der verglichenen Pakete. Das erste Paket liefert den Startwert.")
                    }
                }
                .font(.caption)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            }
        }
        .padding(.top, 4)
    }

    private var counters: some View {
        Grid(alignment: .leading, horizontalSpacing: 12) {
            GridRow {
                Text("Tripel").foregroundStyle(.secondary)
                Text(tripletCount?.formatted() ?? "–").gridColumnAlignment(.trailing)
            }
            if let filterStatistics, let path {
                AlgoStatsView(path: path, statistics: filterStatistics)
            }
        }
    }

    private func phaseIcon(done: Bool, active: Bool) -> some View {
        let running = active && isRunning && !done
        return Image(systemName: done ? "checkmark" : running ? "arrow.triangle.2.circlepath" : "minus")
            .symbolEffect(.rotate, isActive: running && !paused && !reduceMotion)
            .foregroundStyle(done || running ? Color.accentColor : .secondary)
            .accessibilityLabel(done ? Text("Fertig") : running ? (paused ? Text("Pausiert") : Text("Läuft")) : Text("Nicht abgeschlossen"))
    }
}

/// Eine Zeile fasst bei Platzmangel mehrere Bereiche je Kreis zusammen.
private struct RangeDots: View {
    let completed: Int
    let active: Int
    let total: Int

    var body: some View {
        Canvas { context, size in
            let count = min(total, Int((size.width + 4) / 13))
            guard count > 0 else { return }
            let done = completed == total ? count : min(count - 1, Int(Double(completed) / Double(total) * Double(count)))
            let busy = active > 0 ? max(1, Int((Double(active) / Double(total) * Double(count)).rounded())) : 0
            for index in 0..<count {
                let circle = Path(ellipseIn: CGRect(x: CGFloat(index) * 13 + 0.5, y: 0.5, width: 8, height: 8))
                if index < done + busy {
                    context.fill(circle, with: .color(Color.accentColor.opacity(index < done ? 1 : 0.4)))
                } else {
                    context.stroke(circle, with: .color(.secondary), lineWidth: 1)
                }
            }
        }
        .frame(height: 9)
        .accessibilityHidden(true)
    }
}

/// Verteilt aktive Pakete auf die verfügbaren Spalten. Im Core-Bereich kann
/// die verfügbare Höhe kleiner sein als die benötigte Höhe des Rasters.
private struct PackageProgress: View {
    let snapshot: EulerCore.Progress.Snapshot
    @ScaledMetric private var columnWidth: CGFloat = 240
    @State private var width: CGFloat = 0
    @State private var slots: [EulerZiegelCore.Edge] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            let active = snapshot.activeFractions.count
            let ready = snapshot.activeFractions.values.count { $0 == 1 }
            Text("Aktive Pakete: \(active) von \(snapshot.parallelism) · davon \(ready) fertig · \(active - ready) in Arbeit")
                .font(.subheadline.weight(.medium))
            ViewThatFits(in: .vertical) {
                bars.fixedSize(horizontal: false, vertical: true)
                ScrollView { bars }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .onChange(of: snapshot.activeRanges, initial: true) { _, active in
            updateSlots(active)
        }
    }

    /// Behält alle noch passenden Plätze und füllt Lücken mit neuen oder hinteren Paketen.
    private func updateSlots(_ active: Set<EulerZiegelCore.Edge>) {
        let visible = slots.prefix(active.count)
        var incoming = active.subtracting(visible).sorted().makeIterator()
        var next = visible.compactMap { active.contains($0) ? $0 : incoming.next() }
        while let edge = incoming.next() { next.append(edge) }
        slots = next
    }

    private var bars: some View {
        let capacity = max(1, Int((width + 20) / (columnWidth + 20)))
        let count = min(capacity, snapshot.parallelism)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 20), count: count)
        return LazyVGrid(columns: columns, spacing: 12) {
            ForEach(slots, id: \.self) { edge in
                if let fraction = snapshot.activeFractions[edge] {
                    VStack(spacing: 4) {
                        HStack(spacing: 6) {
                            Text("ab \(edge)")
                            Spacer(minLength: 0)
                            if let duration = snapshot.activeDurations[edge] {
                                Text(duration.formatted(.units(allowed: [.minutes, .seconds], width: .narrow,
                                                               fractionalPart: .show(length: 1))))
                                    .foregroundStyle(.secondary)
                            }
                            Text(fraction, format: .percent.precision(.fractionLength(0)).rounded(rule: .down))
                                .fontWeight(.medium)
                                .frame(minWidth: 46, alignment: .trailing)
                        }
                        .font(.callout)
                        ProgressView(value: fraction)
                            .progressViewStyle(.linear)
                            .accessibilityLabel("Paket ab \(edge)")
                    }
                }
            }
        }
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
            if let configuration = try? EulerCore.Configuration(from: 1, to: 9900, algorithm: algorithm, rangeSize: 100) {
                CoreActivityView(snapshot: EulerCore.Progress(configuration: configuration).snapshot(),
                                 path: configuration.path, isRunning: true,
                                 brickCount: 1204, tripletCount: nil, filterStatistics: .init(),
                                 activeCount: 0, saving: {
                                     var status = SaveStatus(lastSaved: .now)
                                     status.computed(18_000)
                                     return status
                                 }())
            }
        }
    }
    .padding()
    .frame(width: 480)
}

#if DEBUG
private struct AnalysisPreview: PreviewModifier {
    static func makeSharedContext() async throws -> (EulerCore.Progress.Snapshot, Int) {
        let config = try EulerCore.Configuration(from: 1, to: 10_000, workers: 2, rangeSize: 1_000)
        let progress = EulerCore.Progress(configuration: config)
        var count = 0
        for try await batch in EulerCore.batches(config, addOns: .init(enabled: true, progress: progress)) {
            count += batch.bricks.count
        }
        return (progress.snapshot(), count)
    }

    func body(content: Content, context: (EulerCore.Progress.Snapshot, Int)) -> some View {
        CoreActivityView(snapshot: context.0, path: nil, isRunning: false,
                         brickCount: context.1, tripletCount: nil, filterStatistics: nil, activeCount: 0)
            .padding()
            .frame(width: 480)
    }
}

#Preview("Laufzeitanalyse", traits: .modifier(AnalysisPreview())) {
    EmptyView()
}
#endif
