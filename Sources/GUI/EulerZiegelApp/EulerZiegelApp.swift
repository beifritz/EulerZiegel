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
    @State private var mode: ScanMode
    @State private var layout = ScanPaneLayout()

    init(viewModel: ScanViewModel, storeViewModel: StoreViewModel) {
        self.viewModel = viewModel
        self.storeViewModel = storeViewModel
        _mode = State(initialValue: storeViewModel.check?.viewModel.isRunning == true ? .check : .scan)
    }

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            List(AppDestination.allCases, id: \.self, selection: $selection) { destination in
                destination.label
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if viewModel.calibration.isMeasuring {
                    Button("Messung stoppen", systemImage: "stop.fill") { viewModel.calibration.stop() }
                        .controlSize(.small)
                        .padding(8)
                } else if viewModel.isScanning || storeViewModel.check?.viewModel.isRunning == true {
                    Button {
                        mode = viewModel.isScanning ? .scan : .check
                        selection = .scan
                    } label: {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.small)
                            Text(viewModel.isScanning ? "Scan läuft" : "Prüfung läuft")
                                .font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Zum laufenden Vorgang wechseln")
                    Divider()
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                StoreControls(viewModel: storeViewModel)
                    .disabled(viewModel.calibration.isMeasuring)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 300)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            switch selection {
            case .scan:
                ScanView(viewModel: viewModel, storeViewModel: storeViewModel, mode: $mode, layout: $layout)
            case .series:
                SeriesListView(viewModel: storeViewModel, scan: viewModel) { series in
                    mode.select(.check, scan: viewModel, storage: storeViewModel, series: series)
                    if mode == .check && storeViewModel.check?.series.id == series.id { selection = .scan }
                }
            case .runs:
                RunsListView(viewModel: storeViewModel)
            case .bricks:
                BricksListView(viewModel: storeViewModel)
            case .stats:
                StatsView(viewModel: storeViewModel)
            }
        }
        .onChange(of: storeViewModel.store.map(ObjectIdentifier.init)) {
            viewModel.storesResults = false
            mode = .scan
        }
        .onChange(of: storeViewModel.check == nil) {
            if storeViewModel.check == nil { mode = .scan }
        }
        .frame(minWidth: 960, idealWidth: 1320, minHeight: 620, idealHeight: 960)
    }
}
#endif
