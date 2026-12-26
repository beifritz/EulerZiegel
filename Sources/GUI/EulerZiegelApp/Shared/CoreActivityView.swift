import SwiftUI
import EulerZiegelCore

/// Gemeinsamer Arbeitsstand für Scan und Prüfung.
///
/// Oben stehen Zustand, Fortschritt, Restzeit, Funde, Sicherungsstand und Pakete;
/// Kanten/s steht als Drehzahlmesser in der Ziegelzeile; Balken je Worker erscheinen automatisch
/// erst, wenn ein Paket 1 s überschreitet (Balkenschalter „auto“, „an“, „aus“). Phasen, Fachzähler und Laufzeitanalyse liegen unter „Details“, die Startwerte des
/// Laufs unter „Laufeinstellungen“. Speicherbalken und Zählerliste der Filterstatistik zeigt der
/// Bereich „Filterstatistik“ (`FilterStatisticsPane`).
struct CoreActivityView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("activityDetailsExpanded") private var detailsExpanded = false
    @AppStorage("activitySettingsExpanded") private var settingsExpanded = false
    /// Sichtbarkeit der Balken je Worker: automatisch, immer an oder immer aus; bleibt über Läufe erhalten.
    @AppStorage("activityBarsMode") private var barsMode = BarsMode.automatic
    /// Die Automatik hat im laufenden Lauf langsame Pakete erkannt; danach bleiben die Balken an,
    /// und die Paketzeiten werden dafür nicht mehr ausgewertet.
    @State private var slowLatched = false
    let snapshot: EulerCore.Progress.Snapshot?
    /// Einstellungen beim Start; nil vor dem ersten Lauf.
    let settings: RunSettings?
    private var path: EulerCore.Path? { settings?.configuration.path }
    let isRunning: Bool
    var state: EulerCore.RunControl.State? = nil
    /// Vergebene, noch nicht gelieferte Teilstücke; ersetzt bei angeforderter Pause die Restzeit.
    var outstandingChunks = 0
    let brickCount: Int
    let tripletCount: Int?
    let filterStatistics: EulerCore.FilterStatistics?
    let activeCount: Int
    /// Ein Prüfpaket zählt nach dem Vergleich mit dem Bestand.
    var checkProgress: (completed: Int, total: Int)? = nil
    /// Sicherungsstand; nil ohne Ablage.
    var saving: SaveStatus? = nil

    private var paused: Bool { state == .paused }

    /// Unterhalb dieser mittleren Paketzeit sind Balken je Worker nicht lesbar; dann genügt der Drehzahlmesser.
    static let fastPackageSeconds = 1.0

    var body: some View {
        let analysis = snapshot.flatMap { RunAnalysis($0) }
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                stateLabel
                ProgressView(value: snapshot?.searchFraction ?? 0)
                    .progressViewStyle(.linear)
                // Reservierte Breiten: Wechselnde Textlängen verschieben den Balken nicht.
                Text(snapshot?.searchFraction.formatted(.percent.precision(.fractionLength(0))) ?? "–")
                    .reserving(Text(1.0, format: .percent.precision(.fractionLength(0))), alignment: .trailing)
                if isRunning {
                    Group {
                        if state == .requested {
                            Text(outstandingChunks: outstandingChunks).monospacedDigit()
                        } else {
                            Text(analysis?.remainingText.map { "noch ca. \($0)" } ?? "")
                        }
                    }
                    .foregroundStyle(.secondary)
                    .reserving(Text(verbatim: "noch ca. 88h 88min 88,888s"), alignment: .leading)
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
                    // Immer sichtbar und mit fester Breite: Der Wert pendelt zwischen
                    // Übernahme und Sicherung oft zwischen 0 und N; Ausblenden bei 0 oder
                    // eine wechselnde Stellenzahl ließen die Zeile flackern.
                    Text(verbatim: "·").foregroundStyle(.secondary)
                    Text("offen \(Self.paddedCount(saving.openEdges)) Kanten")
                        .monospacedDigit()
                }
                Spacer()
                if let analysis { tachometer(analysis) }
            }
            .help(saving == nil ? "" : "Berechnete Ergebnisse werden spätestens nach 10 s, bei Pause und am Ende in der Datenbank gesichert.")
            HStack {
                Text(checkProgress == nil ? "Pakete" : "Geprüfte Pakete").fixedSize()
                if let counts = checkProgress ?? snapshot.map({ (completed: $0.completedRanges, total: $0.totalRanges) }) {
                    RangeDots(completed: counts.completed, active: isRunning ? activeCount : 0, total: counts.total)
                    Text("\(counts.completed) / \(counts.total)")
                        .reserving(Text("\(counts.total) / \(counts.total)"), alignment: .trailing)
                        .accessibilityValue("\(counts.completed) von \(counts.total) erledigt, \(isRunning ? activeCount : 0) in Arbeit")
                } else {
                    Spacer()
                    Text("–")
                }
                barsToggle(analysis)
                    .opacity(barsPossible ? 1 : 0)
                    .disabled(!barsPossible)
            }
            if barsPossible, let snapshot, showsBars(analysis) {
                Divider()
                PackageProgress(snapshot: snapshot)
            }
            // Nebeneinander, wenn die Breite reicht: Das spart Höhe, sodass aufgeklappte Details
            // seltener eine Scrollleiste ein- und ausblenden.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 12) { disclosures(analysis) }
                VStack(alignment: .leading, spacing: 8) { disclosures(analysis) }
            }
        }
        .monospacedDigit()
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: isRunning) { if isRunning { slowLatched = false } }
        .onChange(of: slowLatched || packagesFast(analysis) == false) { _, slow in
            if slow { slowLatched = true }
        }
    }

    /// Aufklappbare Karten „Details“ und „Laufeinstellungen“ im Stil der Profilkarten.
    ///
    /// Die ruhigen Laufeinstellungen stehen vorn, die Details mit wechselnden Zahlen dahinter.
    /// Feste Wunschbreiten statt der Textbreite entscheiden, ob beide nebeneinander passen;
    /// so wechselt die Anordnung nicht mit den Zählerständen.
    @ViewBuilder
    private func disclosures(_ analysis: RunAnalysis?) -> some View {
        if let settings {
            // Lange Zeilen brechen um.
            ActivityCard(title: "Laufeinstellungen", isExpanded: $settingsExpanded) {
                RunSettingsSummary(settings: settings)
            }
            .frame(minWidth: 240, idealWidth: 320, maxWidth: .infinity, alignment: .leading)
        }
        // Raum für vier Spalten der Filterzähler, so breit wie die Mindestbreite der Profilkarten.
        ActivityCard(title: "Details", isExpanded: $detailsExpanded) {
            details(analysis)
        }
        .frame(minWidth: 540, idealWidth: 540, maxWidth: .infinity, alignment: .leading)
    }

    /// Balken je Worker sind nur während der Suche mit mehreren Paketen sinnvoll; vorher bleibt
    /// der Schalter verborgen.
    private var barsPossible: Bool {
        isRunning && snapshot.map { $0.totalRanges > 1 && !$0.isPreparing } == true
    }

    /// Automatische Sichtbarkeit: aus, bis langsame Pakete erkannt sind; dann an bis Laufende.
    /// Kurze Scans zeigen so keine kurz aufblitzenden Balken.
    private func automaticBars(_ analysis: RunAnalysis?) -> Bool {
        slowLatched || packagesFast(analysis) == false
    }

    /// Schnelle Pakete (Hase), solange die Automatik nicht auf langsam eingerastet ist.
    private func fastPackages(_ analysis: RunAnalysis?) -> Bool {
        !slowLatched && packagesFast(analysis) == true
    }

    /// Urteil über die Paketzeit. Langsam, sobald ein aktives Paket die Schwelle überschreitet
    /// oder nach der ersten vollen Welle (so viele Pakete wie Worker) die mittlere Paketzeit
    /// darüber liegt. Schnell erst nach der ersten vollen Welle. Ein kurzes Randpaket am Anfang
    /// macht die Pakete so nicht schnell.
    /// - Returns: nil, solange noch kein Urteil möglich ist.
    private func packagesFast(_ analysis: RunAnalysis?) -> Bool? {
        guard let snapshot else { return nil }
        let limit = Duration.seconds(Self.fastPackageSeconds)
        if snapshot.activeDurations.values.contains(where: { $0 >= limit }) { return false }
        guard let analysis, analysis.count >= snapshot.parallelism else { return nil }
        return analysis.meanSeconds < Self.fastPackageSeconds
    }

    private func showsBars(_ analysis: RunAnalysis?) -> Bool {
        switch barsMode {
        case .automatic: automaticBars(analysis)
        case .on: true
        case .off: false
        }
    }

    /// Schaltet reihum automatisch → an → aus, z. B. um bei Paketen um 1 s das Umschalten
    /// der Automatik zu vermeiden oder bei schnellen Paketen das Gezappel zu sehen.
    private func barsToggle(_ analysis: RunAnalysis?) -> some View {
        let shown = showsBars(analysis)
        return Button {
            barsMode = barsMode.next
        } label: {
            HStack(spacing: 2) {
                Image(systemName: shown ? "chart.bar.fill" : "chart.bar")
                Text(barsMode.title).font(.caption)
            }
            // Feste Wahl hervorgehoben, damit die abgeschaltete Automatik auffällt.
            .foregroundStyle(barsMode == .automatic ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.accentColor))
        }
        .buttonStyle(.borderless)
        .help(Text("Balken je Worker: ") + Text(barsMode.title) + Text(" – Klick wechselt zu ") + Text(barsMode.next.title))
        .accessibilityLabel(Text("Balken je Worker"))
        .accessibilityValue(Text(barsMode.title))
    }

    /// Modi des Balkenschalters.
    enum BarsMode: String {
        case automatic, on, off

        var next: BarsMode {
            switch self {
            case .automatic: .on
            case .on: .off
            case .off: .automatic
            }
        }

        var title: LocalizedStringKey {
            switch self {
            case .automatic: "auto"
            case .on: "an"
            case .off: "aus"
            }
        }
    }

    /// Drehzahlmesser: Kanten je Sekunde, unabhängig von der Workerzahl; bei schnellen Paketen ein Hase.
    /// Formatiert eine Anzahl rechtsbündig in fester Länge, z. B. „      157“.
    ///
    /// Vorn aufgefüllt wird mit Ziffernleerzeichen (U+2007), die so breit sind wie eine Ziffer
    /// mit `monospacedDigit()`. So bleibt der Text unabhängig von der Stellenzahl gleich lang,
    /// bis die Zahl die 9 Zeichen von „8.888.888“ übersteigt.
    /// - Parameter count: Anzuzeigende Anzahl.
    /// - Returns: Die lokal formatierte Zahl, vorn auf mindestens 9 Zeichen aufgefüllt.
    static func paddedCount(_ count: Int) -> String {
        let digits = count.formatted(.number)
        return String(repeating: "\u{2007}", count: max(0, 9 - digits.count)) + digits
    }

    private func tachometer(_ analysis: RunAnalysis) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "gauge.with.needle").foregroundStyle(.secondary)
            // Feste Breite für den Wert und ein stets reservierter Platz für den Hasen: Die Anzeige
            // springt weder bei wechselnder Stellenzahl noch beim Erscheinen des Hasen seitlich.
            Text("\(analysis.rateText) Kanten/s")
                .reserving(Text("\(888_888_888.formatted()) Kanten/s"), alignment: .trailing)
            let fast = fastPackages(analysis)
            Image(systemName: "hare.fill")
                .foregroundStyle(Color.accentColor)
                .opacity(fast ? 1 : 0)
                .accessibilityHidden(!fast)
                .accessibilityLabel(Text("Schnelle Pakete"))
        }
        .help("Abgeschlossene Kanten je Sekunde seit Beginn der Suche. Unter \(Self.fastPackageSeconds.formatted()) s je Paket entfallen die Balken je Worker.")
    }

    /// Zustandstitel; der längste bestimmt die Breite der Zustandsanzeige.
    private static let stateTitles: [LocalizedStringKey] = ["Pausiert", "Pause angefordert", "Läuft",
                                                            "Vorbereitung", "Beendet", "Bereit"]

    /// Zustand des Laufs mit dem Symbol der laufenden Phase, in fester Breite.
    private var stateLabel: some View {
        let title: LocalizedStringKey = switch (isRunning, state) {
        case (true, .paused): "Pausiert"
        case (true, .requested): "Pause angefordert"
        case (true, _): snapshot?.isPreparing == false ? "Läuft" : "Vorbereitung"
        case (false, _): snapshot?.hasEnded == true ? "Beendet" : "Bereit"
        }
        return HStack(spacing: 4) {
            phaseIcon(done: !isRunning && snapshot?.hasEnded == true, active: isRunning)
            ZStack(alignment: .leading) {
                ForEach(Self.stateTitles.indices, id: \.self) { Text(Self.stateTitles[$0]).hidden() }
                Text(title)
            }
            .fontWeight(.medium)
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
            counters
            if let analysis {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Laufzeitanalyse")
                    // Zwei Zeilen fest reserviert: wechselnde Textlängen brechen sonst mal ein-, mal zweizeilig um.
                    Text(analysis.measurements)
                        .lineLimit(2, reservesSpace: true)
                        .help("Abgeschlossene Pakete, mittlere Paketdauer und Durchsatz je Worker")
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
                Text(tripletCount?.formatted() ?? "–").reservingCount().gridColumnAlignment(.trailing)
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

/// Karte wie im Profil (`GroupBox`), deren Inhalt sich über die Überschrift auf- und zuklappen lässt.
private struct ActivityCard<Content: View>: View {
    let title: LocalizedStringKey
    @Binding var isExpanded: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        GroupBox {
            if isExpanded {
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(6)
            }
        } label: {
            Button {
                isExpanded.toggle()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(title)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? Text("Aufgeklappt") : Text("Zugeklappt"))
        }
    }
}

/// Kompakte Übersicht der Laufeinstellungen in der Aktivitätsanzeige.
private struct RunSettingsSummary: View {
    let settings: RunSettings

    var body: some View {
        let configuration = settings.configuration
        let edges = configuration.selection.reduce(0) { $0 + $1.count }
        let packages = configuration.selection.reduce(0) {
            $0 + EulerCore.Configuration.packageCount(in: $1, size: configuration.rangeSize)
        }
        let selection = configuration.selection
            .map { "\($0.lowerBound.formatted())–\($0.upperBound.formatted())" }
            .joined(separator: ", ")
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 4) {
            GridRow {
                Text("Reihe").foregroundStyle(.secondary)
                Text(configuration.contract.series)
                    .help("Suchweg, vollständige Optionen und kleinste Kante")
            }
            GridRow {
                Text("Auswahl").foregroundStyle(.secondary)
                Text("\(selection) (\(edges.formatted()) Kanten)")
                    .lineLimit(3)
                    .help("Gerechnete Bereiche der größten Kante; gesicherte Kanten entfallen beim Start")
            }
            GridRow {
                Text("Ausführung").foregroundStyle(.secondary)
                Text("Worker \(configuration.workers.formatted()) · Paketgröße \(configuration.rangeSize.formatted()) · Pakete \(packages.formatted()) · \(configuration.priority.title)")
            }
            GridRow {
                Text("Add-ons").foregroundStyle(.secondary)
                Text(settings.addOns.enabled
                     ? "allgemein: \(AddOnCatalog.summary(AddOnCatalog.general, in: settings.addOns)) · Suchweg: \(AddOnCatalog.summary(AddOnCatalog.path, in: settings.addOns))"
                     : "aus")
            }
        }
        .font(.caption)
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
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

/// Zeigt je Worker einen festen Platz. Ein Paket behält seinen Platz bis zum Abschluss,
/// freie Plätze bleiben sichtbar (z. B. Nachläufer vor einer Pause). Im Core-Bereich kann
/// die verfügbare Höhe kleiner sein als die benötigte Höhe des Rasters.
private struct PackageProgress: View {
    let snapshot: EulerCore.Progress.Snapshot
    @ScaledMetric private var columnWidth: CGFloat = 240
    /// Spalten, die in die verfügbare Breite passen; nur ganze Änderungen lösen ein Neuzeichnen aus.
    @State private var capacity = 1
    /// Platzvergabe zwischen zwei Darstellungen; ihre Änderung löst selbst kein Neuzeichnen aus.
    @State private var assigner = SlotAssigner()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            let active = snapshot.activeFractions.count
            let ready = snapshot.activeFractions.values.count { $0 == 1 }
            Text("Aktive Pakete: \(active) von \(snapshot.parallelism) · davon \(ready) fertig · \(active - ready) in Arbeit")
                .font(.subheadline.weight(.medium))
            // Die Plätze werden beim Zeichnen vergeben statt per `onChange`: Bei sehr kleinen
            // Paketen wechseln die aktiven Pakete mehrmals je Frame.
            let slots = assigner.slots(for: snapshot.activeRanges, parallelism: snapshot.parallelism)
            ViewThatFits(in: .vertical) {
                bars(slots).fixedSize(horizontal: false, vertical: true)
                ScrollView { bars(slots) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: Int.self) { [columnWidth] proxy in
            max(1, Int((proxy.size.width + 20) / (columnWidth + 20)))
        } action: { capacity = $0 }
    }

    private func bars(_ slots: [EulerZiegelCore.Edge?]) -> some View {
        let count = min(capacity, snapshot.parallelism)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 20), count: count)
        return LazyVGrid(columns: columns, spacing: 12) {
            // Identität je Platz: Ein Paketwechsel ändert nur Werte, keine Ansichten.
            ForEach(slots.indices, id: \.self) { index in
                let edge = slots[index]
                PackageBar(edge: edge, fraction: edge.flatMap { snapshot.activeFractions[$0] },
                           duration: edge.flatMap { snapshot.activeDurations[$0] })
            }
        }
    }
}

/// Vergibt feste Plätze je Worker. Ein Paket behält seinen Platz bis zum Abschluss.
@MainActor
private final class SlotAssigner {
    /// Untergrenze des Pakets je Platz; nil ist ein freier Platz.
    private var slots: [EulerZiegelCore.Edge?] = []

    /// Behält die Plätze laufender Pakete und vergibt freie Plätze in aufsteigender Reihenfolge.
    /// Mehr aktive Pakete als Worker erhalten zusätzliche Plätze am Ende.
    /// - Parameters:
    ///   - active: Untergrenzen der aktiven Pakete.
    ///   - parallelism: Zahl der Worker.
    /// - Returns: Plätze; gleiche Eingaben ergeben dieselben Plätze.
    func slots(for active: Set<EulerZiegelCore.Edge>, parallelism: Int) -> [EulerZiegelCore.Edge?] {
        var next = slots.map { $0.flatMap { active.contains($0) ? $0 : nil } }
        if next.count < parallelism {
            next += Array(repeating: nil, count: parallelism - next.count)
        }
        var incoming = active.subtracting(next.compactMap { $0 }).sorted().makeIterator()
        for index in next.indices where next[index] == nil {
            guard let edge = incoming.next() else { break }
            next[index] = edge
        }
        while let edge = incoming.next() { next.append(edge) }
        while next.count > parallelism, next.last == .some(nil) { next.removeLast() }
        slots = next
        return next
    }
}

/// Ein Platz der Paketansicht mit fester Höhe, belegt oder frei.
private struct PackageBar: View {
    let edge: EulerZiegelCore.Edge?
    let fraction: Double?
    let duration: Duration?

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                if let edge {
                    Text("ab \(edge)")
                } else {
                    Text("frei").foregroundStyle(.tertiary)
                }
                Spacer(minLength: 0)
                if let duration {
                    Text(duration.formatted(.units(allowed: [.minutes, .seconds], width: .narrow,
                                                   fractionalPart: .show(length: 1))))
                        .foregroundStyle(.secondary)
                }
                Text(fraction.map { $0.formatted(.percent.precision(.fractionLength(0)).rounded(rule: .down)) } ?? "")
                    .fontWeight(.medium)
                    .frame(minWidth: 46, alignment: .trailing)
            }
            .font(.callout)
            ProgressView(value: fraction ?? 0)
                .progressViewStyle(.linear)
                .opacity(edge == nil ? 0.3 : 1)
                .accessibilityLabel(edge.map { Text("Paket ab \($0)") } ?? Text("Freier Platz"))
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
                Text(statistics.scales, format: .number).reservingCount()
                Text("Partner")
                Text(statistics.partners, format: .number).reservingCount()
            }
            GridRow {
                Text("Paarprüfungen")
                Text(statistics.pairChecks, format: .number).reservingCount()
                Text("Paar-Hits")
                Text(statistics.pairHits, format: .number).reservingCount()
            }
        } else if fields.contains(\.candidates) {
            GridRow {
                Text("Kandidaten")
                Text(statistics.candidates, format: .number).reservingCount()
                Text("Paritätsfilter")
                Text(statistics.parityRejected, format: .number).reservingCount()
            }
            GridRow {
                Text("Quadratprüfungen")
                Text(statistics.squareChecks, format: .number).reservingCount()
                Text("Treffer")
                Text(statistics.hits, format: .number).reservingCount()
            }
        }
    }
}

private extension View {
    /// Reserviert die Breite eines Mustertexts, damit wechselnde Textlängen
    /// benachbarte Ansichten nicht verschieben.
    /// - Parameters:
    ///   - template: Längster erwarteter Text.
    ///   - alignment: Ausrichtung des Inhalts in der reservierten Breite.
    func reserving(_ template: Text, alignment: Alignment) -> some View {
        ZStack(alignment: alignment) {
            template.hidden()
            self
        }
        .fixedSize()
    }

    /// Reserviert die Breite einer 15-stelligen Zahl, damit wachsende Zähler die Spalten
    /// daneben nicht bei jeder neuen Stelle verschieben.
    func reservingCount() -> some View {
        reserving(Text(888_888_888_888_888, format: .number), alignment: .trailing)
    }
}

extension Text {
    /// Offene Teilstücke einer angeforderten Pause, z. B. „noch 2 Teilstücke offen“.
    /// - Parameter count: Vergebene, noch nicht gelieferte Teilstücke (`RunControl.outstandingChunks`).
    init(outstandingChunks count: Int) {
        self = count == 1 ? Text("noch 1 Teilstück offen") : Text("noch \(count) Teilstücke offen")
    }
}

#if DEBUG
/// Eigene Einstellungen aller Vorschauen dieser Datei: Balkenschalter „an“, Details und
/// Laufeinstellungen aufgeklappt – unabhängig von den Einstellungen der App.
@MainActor private let previewDefaults: UserDefaults = {
    let defaults = UserDefaults(suiteName: "CoreActivityPreview") ?? .standard
    defaults.set(CoreActivityView.BarsMode.on.rawValue, forKey: "activityBarsMode")
    defaults.set(true, forKey: "activityDetailsExpanded")
    defaults.set(true, forKey: "activitySettingsExpanded")
    return defaults
}()

#Preview("Suchwege") {
    VStack(spacing: 24) {
        ForEach(EulerCore.Algorithm.allCases, id: \.self) { algorithm in
            if let configuration = try? EulerCore.Configuration(from: 1, to: 9900, algorithm: algorithm, rangeSize: 100) {
                CoreActivityView(snapshot: EulerCore.Progress(configuration: configuration).snapshot(),
                                 settings: RunSettings(configuration: configuration, addOns: .init()), isRunning: true,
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
    .defaultAppStorage(previewDefaults)
}

/// Echter kurzer Lauf für die Vorschau: Mit `running` endet er nach der Hälfte der Pakete,
/// damit aktive Pakete im Snapshot stehen; sonst läuft er bis zum Ende.
private struct AnalysisPreview: PreviewModifier {
    var running = false
    var state: EulerCore.RunControl.State? = nil
    var outstandingChunks = 0

    struct Run {
        let configuration: EulerCore.Configuration
        let half: EulerCore.Progress.Snapshot
        let end: EulerCore.Progress.Snapshot
        let halfBricks: Int
        let endBricks: Int
    }

    static func makeSharedContext() async throws -> Run {
        let config = try EulerCore.Configuration(from: 1, to: 40_000, workers: 4, rangeSize: 1_000)
        // Zwei getrennte Läufe: Der erste bricht nach der Hälfte ab, der zweite läuft durch.
        let first = EulerCore.Progress(configuration: config)
        var half: EulerCore.Progress.Snapshot?
        var halfBricks = 0
        for try await batch in EulerCore.batches(config, addOns: .init(enabled: true, progress: first)) {
            halfBricks += batch.bricks.count
            let snapshot = first.snapshot()
            if snapshot.completedRanges * 2 >= snapshot.totalRanges {
                half = snapshot
                break
            }
        }
        let second = EulerCore.Progress(configuration: config)
        var endBricks = 0
        for try await batch in EulerCore.batches(config, addOns: .init(enabled: true, progress: second)) {
            endBricks += batch.bricks.count
        }
        let end = second.snapshot()
        return Run(configuration: config, half: half ?? end, end: end, halfBricks: halfBricks, endBricks: endBricks)
    }

    func body(content: Content, context: Run) -> some View {
        let snapshot = running ? context.half : context.end
        CoreActivityView(snapshot: snapshot, settings: RunSettings(configuration: context.configuration, addOns: .init()),
                         isRunning: running, state: state, outstandingChunks: outstandingChunks,
                         brickCount: running ? context.halfBricks : context.endBricks,
                         tripletCount: nil, filterStatistics: nil,
                         activeCount: running ? snapshot.activeFractions.count : 0)
            .padding()
            .frame(width: 640)
            // Natürliche Höhe: Sonst drückt das feste Vorschaufenster die Balken zusammen.
            .fixedSize(horizontal: false, vertical: true)
            .defaultAppStorage(previewDefaults)
    }
}

#Preview("Pause angefordert", traits: .modifier(AnalysisPreview(running: true, state: .requested, outstandingChunks: 3))) {
    EmptyView()
}

#Preview("Laufzeitanalyse laufend", traits: .modifier(AnalysisPreview(running: true))) {
    EmptyView()
}

#Preview("Laufzeitanalyse beendet", traits: .modifier(AnalysisPreview())) {
    EmptyView()
}
#endif
