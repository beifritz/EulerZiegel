// Einstiegspunkt der SwiftUI-Oberfläche.
import SwiftUI

#if EULER_GUI
@main
struct EulerZiegelApp: App {
    @State private var viewModel = ScanViewModel()
    @State private var storeViewModel = StoreViewModel()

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

    var label: Label<Text, Image> {
        switch self {
        case .scan:
            Label("Scan", systemImage: "magnifyingglass")
        case .series:
            Label("Reihen", systemImage: "tablecells")
        case .runs:
            Label("Läufe", systemImage: "clock.arrow.circlepath")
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
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 300)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            switch selection {
            case .scan:
                ScanView(viewModel: viewModel)
            case .series:
                SeriesListView(viewModel: storeViewModel)
            case .runs:
                RunsListView(viewModel: storeViewModel)
            }
        }
        .frame(minWidth: 1980, minHeight: 1320)
    }
}
#endif
