import SwiftUI
import EulerZiegelCore

/// Editierbare Sucheinstellungen ohne Datei- oder Suchlogik.
struct ProfileEditor: View {
    @Bindable var viewModel: ScanViewModel

    let storeURL: URL?

    var body: some View {
        SettingsGrid { sections }
    }

    private var sections: some View {
        Group {
            ProfileDataSection(profile: $viewModel.profile, origin: viewModel.originTitle,
                               edited: viewModel.isEditedSinceOrigin)
            SearchPathSection(search: $viewModel.profile.search,
                              firstStart: viewModel.profile.run.ranges.first?.start ?? 1)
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
                ParallelismFields(run: $viewModel.profile.run, automaticTuning: $viewModel.automaticTuning)
                LabeledContent("Zeitbudget") {
                    TextField("Zeitbudget", value: $viewModel.profile.run.timeLimit, format: TimeBudget.Format(),
                              prompt: Text("ohne"))
                        .labelsHidden()
                        .multilineTextAlignment(.trailing)
                        .frame(width: 160)
                }
                .help("Aktive Laufzeit, z. B. 90m, 8h oder 1h30m; danach endet der Scan wie mit Stop. Leer: ohne Budget.")
                HStack {
                    if let count = viewModel.profile.run.batchCount(size: viewModel.profile.run.rangeSize),
                       viewModel.profile.run.workers > 0 {
                        Text("Pakete: \(count) · Parallel bis zu \(min(count, viewModel.profile.run.workers))")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Section("Auswahl (größte Kante)") {
                EdgeRangeEditor(ranges: $viewModel.profile.run.ranges)
            }
            AddOnSections(addOns: $viewModel.profile.addOns, search: viewModel.profile.search)
        }
    }
}
