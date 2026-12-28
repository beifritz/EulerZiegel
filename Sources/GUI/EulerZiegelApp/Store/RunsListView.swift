import SwiftUI
import EulerZiegelCore

/// Such- und Prüfläufe der geöffneten Ablage mit den Details der ausgewählten Zeile.
///
/// „Fortsetzen…“ übernimmt einen unterbrochenen Suchlauf in den Scan und einen unterbrochenen
/// Prüflauf in die Prüfung seiner Reihe, „Wiederholen…“ jeden
/// Suchlauf mit allen Einstellungen; der Start erfolgt dort. „Als Profil sichern…“ schreibt die
/// Einstellungen eines Suchlaufs als JSON-Profil, etwa für die CLI.
struct RunsListView: View {
    let viewModel: StoreViewModel
    /// Ob gerade ein Lauf übernommen werden darf (kein Scan und keine Prüfung aktiv).
    var canContinue = false
    /// Übernimmt einen Suchlauf mit seinen Einstellungen in den Scan.
    var continueRun: (SearchRun) -> Void = { _ in }
    /// Übernimmt einen Suchlauf unverändert in den Scan.
    var repeatRun: (SearchRun) -> Void = { _ in }
    /// Übernimmt einen Prüflauf mit seinen Einstellungen in die Prüfung.
    var continueCheck: (SearchRun) -> Void = { _ in }
    @State private var exportItem: ProfileExport?
    @State private var exportName = "profil.json"
    @State private var selection: UUID?
    /// Bereichszeiten des ausgewählten Laufs; nil, solange nicht geladen oder nicht erfasst.
    @State private var rangeTimes: (count: Int, total: Double, longest: Double)?
    /// Kanten der geplanten Auswahl des ausgewählten Suchlaufs, die seine Reihe noch nicht abdeckt;
    /// nil, solange nicht geladen.
    @State private var openEdges: Int?
    /// Lauf, zu dem `rangeTimes` und `openEdges` gehören.
    @State private var loadedRun: UUID?

    private struct DetailKey: Equatable {
        let run: UUID
        let revision: Int
    }

    var body: some View {
        VStack(spacing: 16) {
            if viewModel.runs.isEmpty {
                ContentUnavailableView("Keine Läufe vorhanden", systemImage: "clock")
            } else {
                runsTable
                    .frame(minHeight: StorePane.tableMinimum)
                if let selection, let run = viewModel.runs.first(where: { $0.id == selection }) {
                    TableDetails { details(for: run) }
                        // Neu lesen bei anderem Lauf oder geändertem Bestand; nur ein Laufwechsel leert die Werte.
                        .task(id: DetailKey(run: run.id, revision: viewModel.revision)) {
                            if loadedRun != run.id {
                                rangeTimes = nil
                                openEdges = nil
                                loadedRun = run.id
                            }
                            rangeTimes = try? await viewModel.rangeTimes(run: run.id)
                            openEdges = run.checkedSeries == nil ? try? await viewModel.openEdges(run: run) : nil
                        }
                    if run.checkedSeries == nil {
                        HStack {
                            if let openEdges {
                                Text(openEdges == 0 ? "Auswahl inzwischen vollständig" : "noch \(openEdges) Kanten offen")
                                    .foregroundStyle(.secondary)
                                    .help("Geplante Auswahl des Laufs gegen die heute abgedeckten Bereiche seiner Reihe")
                            }
                            Spacer()
                            Button("Als Profil sichern…") { export(run) }
                                .help("Einstellungen des Laufs als JSON-Profil sichern, etwa für die CLI")
                            Button("Wiederholen…") { repeatRun(run) }
                                .help("Alle Einstellungen des Laufs samt Add-ons in den Scan übernehmen; ohne Datenbank, damit die ganze Auswahl neu gerechnet wird")
                                .disabled(!canContinue)
                            // Nur mit offenem Rest und wenn kein Prozess den Lauf noch rechnet.
                            if run.status != .running, let openEdges, openEdges > 0 {
                                Button("Fortsetzen…") { continueRun(run) }
                                    .help("Profil, Auswahl und Ausführung des Laufs in den Scan übernehmen; der Scan rechnet nur Fehlendes")
                                    .disabled(!canContinue)
                            }
                        }
                    } else if ![.finished, .running].contains(run.status) {
                        HStack {
                            Spacer()
                            Button("Fortsetzen…") { continueCheck(run) }
                                .help("Prüfverfahren, Auswahl und Ausführung des Laufs in die Prüfung übernehmen; sie prüft nur, was noch nicht bestanden ist")
                                .disabled(!canContinue)
                        }
                    }
                }
            }
        }
        .onChange(of: viewModel.storeURL) { selection = nil }
        .fileExporter(isPresented: Binding(get: { exportItem != nil }, set: { if !$0 { exportItem = nil } }),
                      item: exportItem, contentTypes: [.json], defaultFilename: exportName) { result in
            if case .failure(let error) = result { viewModel.errorMessage = error.localizedDescription }
        }
    }

    /// Bereitet das JSON-Profil eines Suchlaufs für den Speicherdialog vor.
    private func export(_ run: SearchRun) {
        do {
            exportItem = ProfileExport(data: try RunProfileStore.encode(ScanViewModel.profile(repeating: run)))
            exportName = "\(run.profileName).json"
        } catch {
            viewModel.errorMessage = error.localizedDescription
        }
    }

    private var runsTable: some View {
        Table(viewModel.runs, selection: $selection) {
            TableColumn("Start") { run in
                Text(run.startedAt, format: .dateTime.day().month().year().hour().minute().second())
            }
            .width(min: 155, ideal: 175)
            // Status und Art gleich nach dem Start, damit sie auch bei schmalem Fenster sichtbar bleiben.
            TableColumn("Status") { run in
                statusLabel(run.status)
            }
            .width(min: 55, ideal: 65)
            TableColumn("Art") { run in
                if run.checkedSeries == nil {
                    Text("Suche")
                } else {
                    Text("Prüfung")
                }
            }
            .width(min: 70, ideal: 80)
            TableColumn("Profilname", value: \.profileName)
                .width(min: 100, ideal: 140)
            TableColumn("Reihe") { run in
                Text(verbatim: run.contract.path + " " + run.optionsText)
                    .help(run.contract.series)
            }
            .width(min: 180, ideal: 320)
            TableColumn("Bereich") { run in
                Text("\(run.contract.lowerEdge)–\(run.contract.upperEdge)")
            }
            .width(min: 120, ideal: 155)
            TableColumn("Dauer") { run in
                if let seconds = run.seconds {
                    Text(Duration.seconds(seconds), format: .time(pattern: .minuteSecond(padMinuteToLength: 1)))
                        .monospacedDigit()
                } else {
                    Text("–")
                }
            }
            .width(min: 62, ideal: 75)
        }
    }

    private func statusLabel(_ status: SearchRunStatus) -> some View {
        let symbol: String
        let title: LocalizedStringKey
        switch status {
        case .finished: (symbol, title) = ("✓", "Abgeschlossen")
        case .cancelled: (symbol, title) = ("⚠", "Abgebrochen")
        case .failed: (symbol, title) = ("✗", "Fehlgeschlagen")
        case .running: (symbol, title) = ("…", "Läuft")
        case .interrupted: (symbol, title) = ("↯", "Unerwartet beendet")
        }
        return Text(verbatim: symbol).help(Text(title)).accessibilityLabel(Text(title))
    }

    private func details(for run: SearchRun) -> some View {
        GroupBox("Laufdetails") {
            VStack(alignment: .leading, spacing: 6) {
                LabeledContent("UUID", value: run.id.uuidString)
                LabeledContent("Core-Version", value: run.contract.coreVersion)
                LabeledContent("Git-Stand", value: run.gitRevision ?? "–")
                LabeledContent("Suchweg", value: run.contract.path)
                LabeledContent("Optionen", value: run.optionsText)
                if let checked = run.checkedSeries {
                    LabeledContent("Geprüfte Reihe", value: checked)
                }
                Divider()
                if let execution = run.execution {
                    LabeledContent("Worker", value: execution.workers.formatted(.number))
                    LabeledContent("Paketgröße", value: execution.rangeSize.formatted(.number))
                    if run.contract.coreVersion.compare("0.17.0", options: .numeric) != .orderedAscending,
                       execution.rangeSize > 0 {
                        let count = execution.selection.reduce(0) {
                            $0 + EulerCore.Configuration.packageCount(in: $1, size: execution.rangeSize)
                        }
                        LabeledContent("Geplante Pakete", value: count.formatted())
                    }
                    LabeledContent("Auswahl (größte Kante)", value: execution.selectionText)
                    LabeledContent("Add-ons", value: execution.addOns)
                    LabeledContent("Priorität", value: execution.priority?.title ?? "–")
                } else {
                    LabeledContent("Ausführung", value: String(localized: "unbekannt (vor Schemaversion 4)"))
                }
                LabeledContent("Rechner", value: run.host?.summary ?? String(localized: "unbekannt"))
                if let rangeTimes {
                    LabeledContent("Rechenzeit der Bereiche",
                                   value: String(localized: """
                                       \(rangeTimes.count.formatted(.number)) Bereiche, Summe \
                                       \(Duration.seconds(rangeTimes.total).formatted(RunDurationFormat.style)), \
                                       längster \(Duration.seconds(rangeTimes.longest).formatted(RunDurationFormat.style))
                                       """))
                }
            }
            .textSelection(.enabled)
            .padding(6)
        }
    }
}

private extension SearchRun {
    var optionsText: String {
        let values = contract.options.values
        return values.isEmpty ? "–" : values.sorted { $0.key < $1.key }
            .map { "\($0.key)=\($0.value)" }.joined(separator: ", ")
    }
}

#if DEBUG
#Preview("Läufe mit Beispieldaten") {
    @Previewable @State var model = StoreViewModel()
    RunsListView(viewModel: model)
        .frame(width: 900, height: 560)
        .previewStore(model)
}
#endif
