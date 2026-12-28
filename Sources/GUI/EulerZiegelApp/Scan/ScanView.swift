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

            GeometryReader { geometry in
                let height = geometry.size.height
                let panes = ScanPane.panes(checking: request != nil,
                                           filterStatistics: FilterStatisticsPane.isShown(scan: viewModel, check: request?.viewModel))
                VStack(spacing: 0) {
                    ForEach(panes, id: \.self) { pane in
                        paneHeader(pane)
                        paneContent(pane)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .frame(height: layout.height(of: pane, in: height, panes: panes))
                            .clipped()
                            .allowsHitTesting(layout.isOpen(pane))
                            .accessibilityHidden(!layout.isOpen(pane))
                        if pane != panes.last {
                            separator(after: pane, height: height, panes: panes)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .onChange(of: ScanPaneLayout.space(in: height, panes: panes), initial: true) { _, space in
                    layout.space = space
                }
            }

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

    private func paneHeader(_ pane: ScanPane) -> some View {
        HStack {
            Button {
                layout.toggle(pane)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: layout.isOpen(pane) ? "chevron.down" : "chevron.right")
                        .frame(width: 14)
                    Text(pane.title(checking: request != nil)).font(.headline)
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(layout.isOpen(pane) ? Text("Ausgeklappt") : Text("Eingeklappt"))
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
        .padding(.horizontal, 10)
        .frame(height: ScanPaneLayout.headerHeight)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 7))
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

    @ViewBuilder
    private func separator(after pane: ScanPane, height: CGFloat, panes: [ScanPane]) -> some View {
        if let next = layout.neighbor(after: pane, panes: panes) {
            ScanDivider { delta in
                layout.resize(pane, next, by: delta, in: height, panes: panes)
            }
        } else {
            Color.clear.frame(height: ScanPaneLayout.separatorHeight)
        }
    }

}

enum ScanPane: CaseIterable {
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
}

/// Verteilt die freie Höhe nach Anteilen. Eingeklappte Bereiche behalten ihren Anteil
/// für das nächste Öffnen, während die übrigen den frei gewordenen Platz nutzen.
///
/// Zu Beginn ist nur „Profil“ offen. Reichen die Mindesthöhen der offenen Bereiche nicht für
/// den Platz, klappt das Öffnen eines Bereichs die übrigen zu; das gilt für Kopfzeile und Seitenleiste.
struct ScanPaneLayout {
    static let headerHeight: CGFloat = 34
    static let separatorHeight: CGFloat = 12
    private var collapsed = Set(ScanPane.allCases).subtracting([.profile])
    private var weights: [ScanPane: CGFloat] = [.profile: 0.40, .core: 0.18, .filterStatistics: 0.14, .dimensions: 0.14, .bricks: 0.28]
    /// Höhe für die Inhalte der Bereiche ohne Kopfzeilen und Trenner, gesetzt von `ScanView`;
    /// nil, solange die Ansicht nicht ausgelegt ist.
    var space: CGFloat?

    func isOpen(_ pane: ScanPane) -> Bool { !collapsed.contains(pane) }

    mutating func toggle(_ pane: ScanPane) {
        if isOpen(pane) {
            collapsed.insert(pane)
        } else {
            open(pane, together: Set(ScanPane.allCases).subtracting(collapsed))
        }
    }

    /// Öffnet genau die angegebenen Bereiche, z. B. nach einer Auswahl in der Seitenleiste.
    /// Passen sie nicht, bleibt nur der neu hinzugekommene offen.
    mutating func show(_ panes: Set<ScanPane>) {
        let open = Set(ScanPane.allCases).subtracting(collapsed)
        if let added = ScanPane.allCases.first(where: { panes.contains($0) && !open.contains($0) }) {
            self.open(added, together: panes.subtracting([added]))
        } else {
            collapsed = Set(ScanPane.allCases).subtracting(panes)
        }
    }

    /// Öffnet `pane` mit den übrigen, wenn ihre Mindesthöhen in `space` passen, sonst allein.
    private mutating func open(_ pane: ScanPane, together others: Set<ScanPane>) {
        let wanted = others.union([pane])
        let fits = space.map { wanted.reduce(0) { $0 + $1.minimum } <= $0 } ?? true
        collapsed = Set(ScanPane.allCases).subtracting(fits ? wanted : [pane])
    }

    /// - Parameter panes: Bereiche des angezeigten Modus (`ScanPane.panes(checking:)`).
    func neighbor(after pane: ScanPane, panes: [ScanPane] = ScanPane.allCases) -> ScanPane? {
        guard isOpen(pane) else { return nil }
        return panes.drop(while: { $0 != pane }).dropFirst().first(where: isOpen)
    }

    /// Höhe für die Inhalte: Gesamthöhe ohne Kopfzeilen und Trenner.
    static func space(in height: CGFloat, panes: [ScanPane]) -> CGFloat {
        height - CGFloat(panes.count) * headerHeight - CGFloat(panes.count - 1) * separatorHeight
    }

    private func scale(in height: CGFloat, panes: [ScanPane]) -> CGFloat {
        let open = panes.filter(isOpen)
        let extra = Self.space(in: height, panes: panes) - open.reduce(0) { $0 + $1.minimum }
        let total = open.reduce(0) { $0 + weights[$1, default: 0] }
        return total > 0 ? max(0, extra) / total : 0
    }

    func height(of pane: ScanPane, in height: CGFloat, panes: [ScanPane] = ScanPane.allCases) -> CGFloat {
        guard isOpen(pane) else { return 0 }
        return pane.minimum + weights[pane, default: 0] * scale(in: height, panes: panes)
    }

    /// Verschiebt ausschließlich die Grenze zwischen zwei offenen Bereichen.
    mutating func resize(_ upper: ScanPane, _ lower: ScanPane, by delta: CGFloat, in height: CGFloat,
                         panes: [ScanPane] = ScanPane.allCases) {
        let factor = scale(in: height, panes: panes)
        guard factor > 0 else { return }
        let amount = min(weights[lower, default: 0] - 0.001, max(0.001 - weights[upper, default: 0], delta / factor))
        weights[upper, default: 0] += amount
        weights[lower, default: 0] -= amount
    }
}

/// Relative Mausbewegung im Fenster, unabhängig vom wandernden Trenner.
private struct ScanDivider: View {
    let move: (CGFloat) -> Void
    @State private var previous: CGFloat = 0
    @State private var hovering = false

    var body: some View {
        ZStack {
            Divider()
            Capsule()
                .fill(hovering ? Color.accentColor : Color.secondary)
                .frame(width: 42, height: 4)
        }
        .frame(height: ScanPaneLayout.separatorHeight)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
            .onChanged { value in
                move(value.translation.height - previous)
                previous = value.translation.height
            }
            .onEnded { _ in previous = 0 })
        .help("Ziehen, um die Bereichshöhe zu ändern")
        .accessibilityElement()
        .accessibilityLabel("Bereichshöhe")
        .accessibilityAdjustableAction { direction in
            move(direction == .increment ? 24 : -24)
        }
    }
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
