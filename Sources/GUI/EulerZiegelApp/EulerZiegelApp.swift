// Einstiegspunkt der SwiftUI-Oberfläche.
import SwiftUI

#if EULER_GUI
@main
struct EulerZiegelApp: App {
    @State private var viewModel = ScanViewModel()

    var body: some Scene {
        WindowGroup {
            AppNavigationView(viewModel: viewModel)
        }
    }
}

/// Bereiche der App in der Reihenfolge der Seitenleiste.
enum AppDestination: Hashable, CaseIterable {
    case scan

    var label: Label<Text, Image> {
        switch self {
        case .scan:
            Label("Scan", systemImage: "magnifyingglass")
        }
    }
}

/// Jedes Fenster verwaltet seine Auswahl und verwendet das gemeinsame Scan-Modell.
private struct AppNavigationView: View {
    let viewModel: ScanViewModel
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
            }
        }
        .frame(minWidth: 660, minHeight: 1320)
    }
}
#endif
