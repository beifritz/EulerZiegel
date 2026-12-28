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
                Toggle("Automatisch abstimmen", isOn: $viewModel.automaticTuning)
                TimeBudgetField(timeLimit: $viewModel.profile.run.timeLimit,
                                help: "Aktive Laufzeit, z. B. 90m, 8h oder 1h30m; danach endet der Scan wie mit Stop. Leer: ohne Budget.")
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
            AdvancedSection(run: $viewModel.profile.run, automaticTuning: viewModel.automaticTuning,
                            addOns: $viewModel.profile.addOns, search: viewModel.profile.search)
        }
    }
}

#Preview {
    ProfileEditor(viewModel: ScanViewModel(), storeURL: nil)
        .frame(width: 1100, height: 760)
}
