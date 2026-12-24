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
