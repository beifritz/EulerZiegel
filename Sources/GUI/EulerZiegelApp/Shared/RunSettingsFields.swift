import SwiftUI
import EulerZiegelCore

/// Suchweg und Optionen; gemeinsam für Scan und Prüfverfahren.
///
/// Mit `firstStart` zeigt der Abschnitt auch die kleinste Kante und damit das ganze
/// Grundprofil einer Reihe (Scan); die Prüfung übernimmt die kleinste Kante der Reihe.
struct SearchPathSection: View {
    @Binding var search: RunProfile.Search
    /// Start des ersten gewählten Bereichs; nil blendet die kleinste Kante aus.
    var firstStart: EulerZiegelCore.Edge? = nil

    var body: some View {
        Section(firstStart == nil ? LocalizedStringKey("Suchweg") : LocalizedStringKey("Grundprofil (Reihe)")) {
            Picker("Algorithmus", selection: $search.algorithm) {
                ForEach(EulerCore.Algorithm.allCases, id: \.self) { algorithm in
                    Text(algorithm.title).tag(algorithm)
                }
            }
            // Ausführungsarten ohne Suchweg für das gewählte Verfahren sind gesperrt.
            Picker("Ausführung", selection: $search.mode) {
                ForEach(EulerCore.Mode.allCases, id: \.self) { mode in
                    Text(mode.title).tag(mode)
                        .disabled(EulerCore.Path.find(algorithm: search.algorithm, mode: mode) == nil)
                }
            }
            .pickerStyle(.segmented)
            // Optionen kommen aus dem Core; jede Achse wird ein eigener Picker.
            ForEach(search.path?.options ?? []) { axis in
                Picker(axis.key, selection: optionBinding(axis)) {
                    ForEach(axis.values, id: \.self) { value in
                        Text(value).tag(value)
                    }
                }
                .help(axis.summary)
            }
            if let firstStart {
                LabeledContent("Kleinste Kante ab (c)") {
                    TextField("Kleinste Kante ab (c)", value: $search.minEdge, format: .number)
                        .labelsHidden()
                        .multilineTextAlignment(.trailing)
                        .frame(width: 160)
                }
                .help("Gilt für alle Bereiche. Eine andere Untergrenze bildet eine eigene Ergebnisreihe.")
                if search.minEdge < 1 || search.minEdge > firstStart {
                    Text("Die kleinste Kante muss mindestens 1 sein und darf den ersten Bereichsstart nicht überschreiten.")
                        .foregroundStyle(.secondary)
                }
            }
        }
        // Optionen gelten je Suchweg; beim Wechsel gelten wieder die Standards.
        // Ein neues Verfahren startet mit seinem bevorzugten Weg.
        .onChange(of: search.algorithm) { _, algorithm in
            search.options = [:]
            search.mode = algorithm.preferredMode
        }
        .onChange(of: search.mode) { search.options = [:] }
    }

    private func optionBinding(_ axis: EulerCore.OptionAxis) -> Binding<String> {
        Binding(
            get: { search.options[axis.key] ?? axis.defaultValue },
            set: { search.options[axis.key] = $0 == axis.defaultValue ? nil : $0 }
        )
    }
}

/// Ausführungsparameter für freie Scans und Bestandsprüfungen.
struct ParallelismFields: View {
    @Binding var run: RunProfile.Run
    @Binding var automaticTuning: Bool
    var sizeLabel: LocalizedStringKey = "Paketgröße"

    var body: some View {
        Toggle("Automatisch abstimmen", isOn: $automaticTuning)
        LabeledContent("Workerzahl") {
            TextField("Workerzahl", value: $run.workers, format: .number)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 160)
        }
        .disabled(automaticTuning)
        LabeledContent(sizeLabel) {
            TextField(sizeLabel, value: $run.rangeSize, format: .number)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 160)
        }
        .disabled(automaticTuning)
        Picker("Priorität", selection: $run.priority) {
            ForEach(EulerCore.Priority.allCases, id: \.self) { priority in
                Text(priority.title).tag(priority)
            }
        }
        .help(run.priority.help)
    }
}

/// Die Zielzeit verändert nur den Vorschlag. Gemessen wird ausschließlich per Knopfdruck.
struct CalibrationFields: View {
    let session: CalibrationSession
    let configuration: EulerCore.Configuration
    let profile: RunProfile

    var body: some View {
        let sample = session.tuning.measurements[.init(configuration)]
        let target = Binding<Double>(
            get: { Double(session.tuning.seconds(for: configuration)) },
            set: { session.tuning.targets[configuration.path.id] = Int($0.rounded()) }
        )
        LabeledContent("Zielzeit je Paket") {
            HStack {
                Slider(value: target, in: 10...60, step: 5) {
                    Text("Zielzeit je Paket")
                }
                .labelsHidden()
                .accessibilityValue("\(Int(target.wrappedValue)) Sekunden")
                .frame(maxWidth: 220)
                Text("\(Int(target.wrappedValue)) s")
                    .monospacedDigit()
                    .fixedSize()
                    .accessibilityHidden(true)
            }
        }
        .help("Richtwert nach der Messung. Kurze Pakete halten mehrere Worker beschäftigt.")
        LabeledContent("Kalibrierung") {
            HStack {
                Text(sample == nil ? "Nicht vorhanden" : "Vorhanden")
                    .foregroundStyle(.secondary)
                Button(sample == nil ? "Jetzt messen" : "Neu messen") {
                    session.measure(configuration, profile: profile)
                }
            }
        }
        if let sample {
            LabeledContent("Gemessen bis") { Text(sample.upperEdge, format: .number) }
            LabeledContent("Je Worker") {
                Text("\(sample.edgesPerSecond, format: .number.precision(.significantDigits(1...3))) Kanten/s")
            }
            .help("Durchsatz des langsamsten Probepakets ohne Vorbereitung")
        }
        if let message = session.message {
            Text(message).foregroundStyle(.secondary)
        }
    }
}

/// Gemeinsame, breitenabhängige Anordnung der Scan- und Prüfeinstellungen.
struct SettingsGrid<Content: View>: View {
    @ViewBuilder let sections: () -> Content

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 540), spacing: 12, alignment: .top)], spacing: 12) {
                ForEach(sections: sections()) { section in
                    GroupBox {
                        Form { section.content }
                            .formStyle(.columns)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(6)
                    } label: {
                        section.header
                    }
                }
            }
            .padding(10)
        }
        .textFieldStyle(.roundedBorder)
    }
}
