// Einstiegspunkt der SwiftUI-Oberfläche.
import SwiftUI

#if EULER_GUI
@main
struct EulerZiegelApp: App {
    @State private var viewModel = ScanViewModel()
    @State private var storeViewModel = StoreViewModel(defaults: .standard)

    var body: some Scene {
        WindowGroup {
            AppNavigationView(viewModel: viewModel, storeViewModel: storeViewModel)
        }
    }
}

/// Bereiche der App in der Reihenfolge der Seitenleiste.
enum AppDestination: Hashable, CaseIterable {
    case scan
    case series
    case runs
    case bricks
    case stats

    var label: Label<Text, Image> {
        switch self {
        case .scan:
            Label("Scan", systemImage: "magnifyingglass")
        case .series:
            Label("Reihen", systemImage: "tablecells")
        case .runs:
            Label("Läufe", systemImage: "clock.arrow.circlepath")
        case .bricks:
            Label("Ziegel", systemImage: "cube")
        case .stats:
            Label("DB-Stats", systemImage: "chart.bar")
        }
    }
}

/// Jedes Fenster verwaltet seine Auswahl und verwendet die gemeinsamen Ansichtsmodelle.
private struct AppNavigationView: View {
    let viewModel: ScanViewModel
    let storeViewModel: StoreViewModel
    @State private var selection: AppDestination = .scan

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            List(AppDestination.allCases, id: \.self, selection: $selection) { destination in
                destination.label
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                StoreControls(viewModel: storeViewModel)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 300)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            switch selection {
            case .scan:
                ScanView(viewModel: viewModel, storeViewModel: storeViewModel)
            case .series:
                SeriesListView(viewModel: storeViewModel, profile: viewModel.profile)
            case .runs:
                RunsListView(viewModel: storeViewModel)
            case .bricks:
                BricksListView(viewModel: storeViewModel)
            case .stats:
                StatsView(viewModel: storeViewModel)
            }
        }
        .onChange(of: storeViewModel.storeURL) { viewModel.storesResults = false }
        .frame(minWidth: 960, idealWidth: 1320, minHeight: 620, idealHeight: 960)
    }
}
#endif
