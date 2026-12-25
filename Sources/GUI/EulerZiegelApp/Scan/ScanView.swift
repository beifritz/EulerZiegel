import SwiftUI
import EulerZiegelCore

/// Scan- und Prüfansicht: ordnet die Bereiche Profil, Core und Ziegelliste an.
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
                #if Debug
                Text(verbatim: "Debug")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                #elseif Release
                Text(verbatim: "Release")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                #else
                Text("Unbekannte Konfiguration")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                #endif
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
                VStack(spacing: 0) {
                    ForEach(ScanPane.allCases, id: \.self) { pane in
                        paneHeader(pane)
                        paneContent(pane)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .frame(height: layout.height(of: pane, in: height))
                            .clipped()
                            .allowsHitTesting(layout.isOpen(pane))
                            .accessibilityHidden(!layout.isOpen(pane))
                        if pane != .bricks {
                            separator(after: pane, height: height)
                        }
                    }
                    Spacer(minLength: 0)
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
            case .bricks:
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
        case .bricks: BricksPane(viewModel: viewModel, storage: storeViewModel, request: request, locked: locked)
        }
    }

    @ViewBuilder
    private func separator(after pane: ScanPane, height: CGFloat) -> some View {
        if let next = layout.neighbor(after: pane) {
            ScanDivider { delta in
                layout.resize(pane, next, by: delta, in: height)
            }
        } else {
            Color.clear.frame(height: ScanPaneLayout.separatorHeight)
        }
    }

}

enum ScanPane: CaseIterable {
    case profile, core, bricks

    func title(checking: Bool) -> LocalizedStringKey {
        switch self {
        case .profile: checking ? "Bestand und Prüfung" : "Profil"
        case .core: "Core"
        case .bricks: checking ? "Abweichungen" : "Ziegelliste"
        }
    }

    /// Symbol des Bereichs in der Seitenleiste.
    func systemImage(checking: Bool) -> String {
        switch self {
        case .profile: checking ? "checklist" : "slider.horizontal.3"
        case .core: "cpu"
        case .bricks: checking ? "exclamationmark.triangle" : "cube"
        }
    }

    var minimum: CGFloat {
        switch self {
        case .profile, .core: 80
        case .bricks: 120
        }
    }
}

/// Verteilt die freie Höhe nach Anteilen. Eingeklappte Bereiche behalten ihren Anteil
/// für das nächste Öffnen, während die übrigen den frei gewordenen Platz nutzen.
struct ScanPaneLayout {
    static let headerHeight: CGFloat = 34
    static let separatorHeight: CGFloat = 12
    private var collapsed: Set<ScanPane> = []
    private var weights: [ScanPane: CGFloat] = [.profile: 0.46, .core: 0.22, .bricks: 0.32]

    func isOpen(_ pane: ScanPane) -> Bool { !collapsed.contains(pane) }

    mutating func toggle(_ pane: ScanPane) {
        collapsed.formSymmetricDifference([pane])
    }

    /// Öffnet genau die angegebenen Bereiche, z. B. nach einer Auswahl in der Seitenleiste.
    mutating func show(_ panes: Set<ScanPane>) {
        collapsed = Set(ScanPane.allCases).subtracting(panes)
    }

    func neighbor(after pane: ScanPane) -> ScanPane? {
        guard isOpen(pane) else { return nil }
        return ScanPane.allCases.drop(while: { $0 != pane }).dropFirst().first(where: isOpen)
    }

    private func scale(in height: CGFloat) -> CGFloat {
        let open = ScanPane.allCases.filter(isOpen)
        let available = height - 3 * Self.headerHeight - 2 * Self.separatorHeight
        let extra = available - open.reduce(0) { $0 + $1.minimum }
        let total = open.reduce(0) { $0 + weights[$1, default: 0] }
        return total > 0 ? max(0, extra) / total : 0
    }

    func height(of pane: ScanPane, in height: CGFloat) -> CGFloat {
        guard isOpen(pane) else { return 0 }
        return pane.minimum + weights[pane, default: 0] * scale(in: height)
    }

    /// Verschiebt ausschließlich die Grenze zwischen zwei offenen Bereichen.
    mutating func resize(_ upper: ScanPane, _ lower: ScanPane, by delta: CGFloat, in height: CGFloat) {
        let factor = scale(in: height)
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
            if layout.isOpen(.bricks) { layout.toggle(.bricks) }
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
            model.scan()
            await model.scanTask?.value
            model.selectedBrick = model.rows.first?.brick
        }
}
