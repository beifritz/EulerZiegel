import SwiftUI
import EulerZiegelCore

/// Editierbare Sucheinstellungen ohne Datei- oder Suchlogik.
struct ProfileEditor: View {
    @Bindable var viewModel: ScanViewModel

    let storeURL: URL?

    /// Beschreibung des gewählten Suchwegs; nil bei nicht existierender Kombination.
    private var path: EulerCore.Path? { viewModel.profile.search.path }

    private var pathName: String {
        CapabilityText.pathName(viewModel.profile.search.algorithm, viewModel.profile.search.mode)
    }

    var body: some View {
        SettingsGrid { sections }
    }

    private var sections: some View {
        Group {
            Section("Profildaten") {
                LabeledContent("Profilname") {
                    TextField("Profilname", text: $viewModel.profile.name).labelsHidden()
                }
                LabeledContent("Notiz") {
                    TextField("Notiz", text: $viewModel.profile.note, axis: .vertical)
                        .labelsHidden()
                        .lineLimit(2...5)
                }
            }
            SearchPathSection(search: $viewModel.profile.search)
            Section("Lauf") {
                HStack {
                    Toggle("In Datenbank speichern", isOn: $viewModel.storesResults)
                        .disabled(storeURL == nil)
                    if let storeURL {
                        Text(storeURL.lastPathComponent).help(storeURL.path)
                    } else {
                        Text("Keine Datenbank geöffnet").foregroundStyle(.secondary)
                    }
                }
                LabeledContent("Kleinste Kante ab (c)") {
                    TextField("Kleinste Kante ab (c)", value: $viewModel.profile.run.minEdge, format: .number)
                        .labelsHidden()
                        .multilineTextAlignment(.trailing)
                        .frame(width: 160)
                }
                .help("Gilt für alle Bereiche. Eine andere Untergrenze bildet eine eigene Ergebnisreihe.")
                if let first = viewModel.profile.run.ranges.first,
                   viewModel.profile.run.minEdge < 1 || viewModel.profile.run.minEdge > first.start {
                    Text("Die kleinste Kante muss mindestens 1 sein und darf den ersten Bereichsstart nicht überschreiten.")
                        .foregroundStyle(.secondary)
                }
                ParallelismFields(run: $viewModel.profile.run, automaticTuning: $viewModel.automaticTuning)
                if viewModel.automaticTuning, let configuration = try? viewModel.profile.configuration() {
                    CalibrationFields(session: viewModel.calibration, configuration: configuration,
                                      profile: viewModel.profile)
                }
                HStack {
                    if let count = viewModel.profile.run.batchCount(size: viewModel.profile.run.rangeSize),
                       viewModel.profile.run.workers > 0 {
                        Text("Pakete: \(count) · Parallel bis zu \(min(count, viewModel.profile.run.workers))")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Section("Bereiche (größte Kante)") {
                EdgeRangeEditor(ranges: $viewModel.profile.run.ranges, rangeSize: viewModel.profile.run.rangeSize)
            }
            Section("Add-ons allgemein") {
                Toggle("Add-ons", isOn: $viewModel.profile.addOns.enabled)
                ForEach(AddOnCatalog.general.filter(\.showsInGUI), id: \.addOn) { descriptor in
                    addOnControl(descriptor)
                        .disabled(!viewModel.profile.addOns.enabled)
                }
            }
            Section("Add-ons des Suchwegs") {
                ForEach(AddOnCatalog.path.filter(\.showsInGUI), id: \.addOn) { descriptor in
                    pathAddOn(descriptor.addOn, isOn: descriptor.isActive(in: viewModel.profile.addOns)) {
                        addOnControl(descriptor)
                    }
                }
            }
        }
    }

    /// Bedienelement eines Add-ons aus dem Katalog: Schalter oder Zahlenfeld.
    @ViewBuilder
    private func addOnControl(_ descriptor: AddOnDescriptor) -> some View {
        switch descriptor.kind {
        case .toggle(let keyPath):
            Toggle(descriptor.guiLabel, isOn: $viewModel.profile.addOns[dynamicMember: keyPath])
        case .count(let keyPath):
            LabeledContent(descriptor.guiLabel) {
                TextField(descriptor.guiLabel, value: $viewModel.profile.addOns[dynamicMember: keyPath], format: .number)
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
                .disabled(!viewModel.profile.addOns.enabled || (!supported && !isOn))
            if !supported && isOn && viewModel.profile.addOns.enabled {
                Text("wirkungslos bei \(pathName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

}
