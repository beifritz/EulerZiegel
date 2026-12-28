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
            Picker("Ausführungsart", selection: $search.mode) {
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

/// Profildaten beider Laufarten: Herkunft, Profilname und Notiz.
struct ProfileDataSection: View {
    @Binding var profile: RunProfile
    /// Aktion, die das Profil zuletzt gefüllt hat, z. B. „Prüfen: Reihe 1“.
    let origin: String
    /// Ob das Profil seit dieser Aktion geändert wurde.
    var edited = false

    var body: some View {
        Section("Profildaten") {
            LabeledContent("Herkunft") {
                HStack(spacing: 4) {
                    Text(origin)
                    if edited {
                        Text("· bearbeitet").foregroundStyle(.secondary)
                    }
                }
            }
            .help("Aktion, die das Profil zuletzt gefüllt hat")
            LabeledContent("Profilname") {
                TextField("Profilname", text: $profile.name).labelsHidden()
            }
            .help("Name, unter dem der Lauf in der Datenbank steht; gilt für Such- und Prüflauf")
            LabeledContent("Notiz") {
                TextField("Notiz", text: $profile.note, axis: .vertical)
                    .labelsHidden()
                    .lineLimit(2...5)
            }
        }
    }
}

/// Karte „Erweitert“ beider Laufarten: Workerzahl, Paketgröße, Priorität und Add-ons.
///
/// Anfangs eingeklappt; dann nennt eine Zeile die aktuellen Werte.
struct AdvancedSection: View {
    @Binding var run: RunProfile.Run
    /// Mit „Automatisch abstimmen“ setzt die Abstimmung Workerzahl und Paketgröße.
    let automaticTuning: Bool
    @Binding var addOns: RunProfile.AddOns
    let search: RunProfile.Search
    @State private var isExpanded = false

    var body: some View {
        Section {
            if isExpanded {
                ParallelismFields(run: $run, automaticTuning: automaticTuning)
                Divider()
                AddOnFields(addOns: $addOns, search: search)
            } else {
                Text("\(run.workers) Worker · Paketgröße \(run.rangeSize) · Priorität \(run.priority.title) · Add-ons \(addOns.enabled ? String(localized: "an") : String(localized: "aus"))")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Button {
                isExpanded.toggle()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text("Erweitert")
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? Text("Aufgeklappt") : Text("Zugeklappt"))
        }
    }
}

/// Add-ons beider Laufarten: allgemeine und wegabhängige Add-ons aus dem Katalog.
struct AddOnFields: View {
    @Binding var addOns: RunProfile.AddOns
    /// Suchweg, nach dem sich die unterstützten wegabhängigen Add-ons richten.
    let search: RunProfile.Search

    /// Beschreibung des gewählten Suchwegs; nil bei nicht existierender Kombination.
    private var path: EulerCore.Path? { search.path }

    private var pathName: String { CapabilityText.pathName(search.algorithm, search.mode) }

    var body: some View {
        Toggle("Add-ons", isOn: $addOns.enabled)
        ForEach(AddOnCatalog.general.filter(\.showsInGUI), id: \.addOn) { descriptor in
            addOnControl(descriptor)
                .disabled(!addOns.enabled)
        }
        Text("Des Suchwegs").font(.subheadline).foregroundStyle(.secondary)
        ForEach(AddOnCatalog.path.filter(\.showsInGUI), id: \.addOn) { descriptor in
            pathAddOn(descriptor.addOn, isOn: descriptor.isActive(in: addOns)) {
                addOnControl(descriptor)
            }
        }
    }

    /// Bedienelement eines Add-ons aus dem Katalog: Schalter oder Zahlenfeld.
    @ViewBuilder
    private func addOnControl(_ descriptor: AddOnDescriptor) -> some View {
        switch descriptor.kind {
        case .toggle(let keyPath):
            Toggle(descriptor.guiLabel, isOn: $addOns[dynamicMember: keyPath])
        case .count(let keyPath):
            LabeledContent(descriptor.guiLabel) {
                TextField(descriptor.guiLabel, value: $addOns[dynamicMember: keyPath], format: .number)
                    .labelsHidden()
            }
        }
    }

    /// Wegabhängiges Add-on: nicht unterstützt und aus → deaktiviert; eingeschaltet → Wert bleibt mit Hinweis.
    @ViewBuilder
    private func pathAddOn<Content: View>(_ addOn: EulerCore.AddOn, isOn: Bool, @ViewBuilder control: () -> Content) -> some View {
        let supported = path?.addOns.contains(addOn) ?? false
        VStack(alignment: .leading, spacing: 2) {
            control()
                .disabled(!addOns.enabled || (!supported && !isOn))
            if !supported && isOn && addOns.enabled {
                Text("wirkungslos bei \(pathName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Ausführungsparameter für freie Scans und Bestandsprüfungen.
struct ParallelismFields: View {
    @Binding var run: RunProfile.Run
    /// Mit „Automatisch abstimmen“ setzt die Abstimmung Workerzahl und Paketgröße.
    let automaticTuning: Bool

    var body: some View {
        LabeledContent("Workerzahl") {
            TextField("Workerzahl", value: $run.workers, format: .number)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 160)
        }
        .disabled(automaticTuning)
        LabeledContent("Paketgröße") {
            TextField("Paketgröße", value: $run.rangeSize, format: .number)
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

/// Zeitbudget der aktiven Laufzeit (`run.timeLimit`); leer bedeutet ohne Budget.
struct TimeBudgetField: View {
    @Binding var timeLimit: Int?
    /// Wirkung im jeweiligen Lauf, z. B. „danach endet der Scan wie mit Stop“.
    let help: LocalizedStringKey

    var body: some View {
        LabeledContent("Zeitbudget") {
            TextField("Zeitbudget", value: $timeLimit, format: TimeBudget.Format(), prompt: Text("ohne"))
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 160)
        }
        .help(help)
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
