import SwiftUI
import EulerZiegelCore

/// Scan- und Prüfansicht: ordnet die Bereiche Profil, Core, Dimensionen (nur Scan) und Ziegelliste an.
///
/// Modus und offene Bereiche wählt die Seitenleiste; die Kopfzeilen klappen zusätzlich ein und aus.
struct ScanView: View {
    @Bindable var viewModel: ScanViewModel
    let storeViewModel: StoreViewModel
    let mode: ScanMode
    @Binding var layout: ScanPaneLayout

    private var target: RunTarget { RunTarget(scan: viewModel, storage: storeViewModel, mode: mode) }
    private var request: CheckRequest? { target.request }
    private var locked: Bool { target.locked }
    private var running: Bool { target.running }

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Group {
                    if let request {
                        Text("Reihe \(request.series.id) prüfen")
                    } else {
                        Text("Scan")
                    }
                }
                .font(.title)
                .fixedSize()
                Spacer()
                if let request {
                    Menu {
                        ForEach(storeViewModel.checkableSeries) { series in
                            Button(series.name) { storeViewModel.selectCheck(series, scan: viewModel) }
                        }
                    } label: {
                        Text(request.series.name).lineLimit(1).truncationMode(.middle)
                    }
                    .frame(maxWidth: 360)
                    .disabled(locked || storeViewModel.isLoading)
                }
            }

            PaneStack(panes: ScanPane.panes(checking: request != nil,
                                            filterStatistics: FilterStatisticsPane.isShown(scan: viewModel, check: request?.viewModel)),
                      layout: $layout,
                      title: { $0.title(checking: request != nil) },
                      accessory: paneAccessory,
                      content: paneContent)

            if !running, let request {
                CheckPlanSummary(viewModel: request.viewModel)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
        .frame(minWidth: 480, minHeight: 560)
        .onChange(of: viewModel.profile.run.ranges) { viewModel.updateParallelism() }
        .onChange(of: viewModel.profile.search.minEdge) { viewModel.updateParallelism() }
        .onChange(of: viewModel.profile.run.priority) { viewModel.updateParallelism() }
        .onChange(of: viewModel.profile.search, initial: true) { viewModel.updateParallelism() }
        .alert("Fehler beim Scan oder bei der Profilverwaltung", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    @ViewBuilder
    private func paneAccessory(_ pane: ScanPane) -> some View {
        switch pane {
        case .profile:
            if request == nil && layout.isOpen(pane) {
                ProfileActions(viewModel: viewModel, locked: locked)
            }
        case .core:
            RunHeaderControls(target: target)
                .layoutPriority(1)
        case .filterStatistics, .dimensions, .bricks:
            EmptyView()
        }
    }

    @ViewBuilder
    private func paneContent(_ pane: ScanPane) -> some View {
        switch pane {
        case .profile: ProfilePane(viewModel: viewModel, storage: storeViewModel, request: request, locked: locked)
        case .core: CorePane(viewModel: viewModel, storage: storeViewModel, request: request, locked: locked)
        case .filterStatistics: FilterStatisticsPane(viewModel: viewModel, request: request)
        case .dimensions: DimensionsScanPane(viewModel: viewModel)
        case .bricks: BricksPane(viewModel: viewModel, storage: storeViewModel, request: request, locked: locked)
        }
    }
}

enum ScanPane: StackPane {
    case profile, core, filterStatistics, dimensions, bricks

    /// Bereiche eines Modus in Anzeigereihenfolge; „Dimensionen“ gibt es nur im Scan.
    /// - Parameters:
    ///   - checking: Prüfmodus statt Scan.
    ///   - filterStatistics: Ob „Filterstatistik“ erscheint (`FilterStatisticsPane.isShown(scan:check:)`).
    /// - Returns: Angezeigte Bereiche.
    static func panes(checking: Bool, filterStatistics: Bool) -> [ScanPane] {
        allCases.filter { pane in
            switch pane {
            case .dimensions: !checking
            case .filterStatistics: filterStatistics
            case .profile, .core, .bricks: true
            }
        }
    }

    func title(checking: Bool) -> LocalizedStringKey {
        switch self {
        case .profile: checking ? "Bestand und Prüfung" : "Profil"
        case .core: "Core"
        case .filterStatistics: "Filterstatistik"
        case .dimensions: "Dimensionen"
        case .bricks: checking ? "Abweichungen" : "Ziegelliste"
        }
    }

    /// Symbol des Bereichs in der Seitenleiste.
    func systemImage(checking: Bool) -> String {
        switch self {
        case .profile: checking ? "checklist" : "slider.horizontal.3"
        case .core: "cpu"
        case .filterStatistics: "square.stack.3d.up"
        case .dimensions: "ruler"
        case .bricks: checking ? "exclamationmark.triangle" : "cube"
        }
    }

    var minimum: CGFloat {
        switch self {
        case .profile, .core, .filterStatistics, .dimensions: 80
        case .bricks: 120
        }
    }

    var weight: CGFloat {
        switch self {
        case .profile: 0.40
        case .core: 0.18
        case .filterStatistics, .dimensions: 0.14
        case .bricks: 0.28
        }
    }
}

typealias ScanPaneLayout = PaneLayout<ScanPane>

extension PaneLayout<ScanPane> {
    /// Zu Beginn ist nur „Profil“ offen.
    init() { self.init(open: [.profile]) }
}

#Preview {
    @Previewable @State var layout = ScanPaneLayout()
    @Previewable @State var model = ScanViewModel()
    ScanView(viewModel: model, storeViewModel: StoreViewModel(), mode: .scan, layout: $layout)
        .frame(width: 1420, height: 1120)
        .onAppear {
            model.automaticTuning = true
            layout.show([.profile, .core, .dimensions])
        }
}

#Preview("Ergebnisse und Details") {
    @Previewable @State var layout = ScanPaneLayout()
    let model = ScanViewModel(batchSearch: { profile, deliver in
        let bricks = [Brick(a: 240, b: 117, c: 44), Brick(a: 480, b: 234, c: 88)].compactMap { $0 }
        await deliver(profile.run.span, bricks, nil, nil)
    })
    ScanView(viewModel: model, storeViewModel: StoreViewModel(), mode: .scan, layout: $layout)
        .frame(width: 760, height: 620)
        .task {
            layout.show([.profile, .bricks])
            model.scan()
            await model.scanTask?.value
            model.selectedBrick = model.rows.first?.brick
        }
}
