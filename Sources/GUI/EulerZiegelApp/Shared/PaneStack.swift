import SwiftUI

/// Bereich einer gestapelten Ansicht mit Kopfzeile zum Klappen, z. B. `ScanPane` oder `StorePane`.
protocol StackPane: CaseIterable, Hashable where AllCases == [Self] {
    /// Mindesthöhe des Inhalts, solange der Bereich offen ist.
    var minimum: CGFloat { get }
    /// Anfänglicher Anteil an der Höhe über den Mindesthöhen.
    var weight: CGFloat { get }
}

/// Verteilt die freie Höhe nach Anteilen. Eingeklappte Bereiche behalten ihren Anteil
/// für das nächste Öffnen, während die übrigen den frei gewordenen Platz nutzen.
///
/// Reichen die Mindesthöhen der offenen Bereiche nicht für den Platz, klappt das Öffnen eines
/// Bereichs die übrigen zu; das gilt für Kopfzeile und Seitenleiste.
struct PaneLayout<Pane: StackPane> {
    static var headerHeight: CGFloat { 34 }
    static var separatorHeight: CGFloat { 12 }
    private var collapsed: Set<Pane>
    private var weights: [Pane: CGFloat]
    /// Höhe für die Inhalte der Bereiche ohne Kopfzeilen und Trenner, gesetzt von `PaneStack`;
    /// nil, solange die Ansicht nicht ausgelegt ist.
    var space: CGFloat?

    /// - Parameter open: Zu Beginn offene Bereiche.
    init(open: Set<Pane>) {
        collapsed = Set(Pane.allCases).subtracting(open)
        weights = Dictionary(uniqueKeysWithValues: Pane.allCases.map { ($0, $0.weight) })
    }

    func isOpen(_ pane: Pane) -> Bool { !collapsed.contains(pane) }

    mutating func toggle(_ pane: Pane) {
        if isOpen(pane) {
            collapsed.insert(pane)
        } else {
            open(pane, together: Set(Pane.allCases).subtracting(collapsed))
        }
    }

    /// Öffnet genau die angegebenen Bereiche, z. B. nach einer Auswahl in der Seitenleiste.
    /// Passen sie nicht, bleibt nur der neu hinzugekommene offen.
    mutating func show(_ panes: Set<Pane>) {
        let open = Set(Pane.allCases).subtracting(collapsed)
        if let added = Pane.allCases.first(where: { panes.contains($0) && !open.contains($0) }) {
            self.open(added, together: panes.subtracting([added]))
        } else {
            collapsed = Set(Pane.allCases).subtracting(panes)
        }
    }

    /// Öffnet `pane` mit den übrigen, wenn ihre Mindesthöhen in `space` passen, sonst allein.
    private mutating func open(_ pane: Pane, together others: Set<Pane>) {
        let wanted = others.union([pane])
        let fits = space.map { wanted.reduce(0) { $0 + $1.minimum } <= $0 } ?? true
        collapsed = Set(Pane.allCases).subtracting(fits ? wanted : [pane])
    }

    /// - Parameter panes: Angezeigte Bereiche, z. B. `ScanPane.panes(checking:filterStatistics:)`.
    func neighbor(after pane: Pane, panes: [Pane]) -> Pane? {
        guard isOpen(pane) else { return nil }
        return panes.drop(while: { $0 != pane }).dropFirst().first(where: isOpen)
    }

    /// Höhe für die Inhalte: Gesamthöhe ohne Kopfzeilen und Trenner.
    static func space(in height: CGFloat, panes: [Pane]) -> CGFloat {
        height - CGFloat(panes.count) * headerHeight - CGFloat(panes.count - 1) * separatorHeight
    }

    private func scale(in height: CGFloat, panes: [Pane]) -> CGFloat {
        let open = panes.filter(isOpen)
        let extra = Self.space(in: height, panes: panes) - open.reduce(0) { $0 + $1.minimum }
        let total = open.reduce(0) { $0 + weights[$1, default: 0] }
        return total > 0 ? max(0, extra) / total : 0
    }

    func height(of pane: Pane, in height: CGFloat, panes: [Pane]) -> CGFloat {
        guard isOpen(pane) else { return 0 }
        return pane.minimum + weights[pane, default: 0] * scale(in: height, panes: panes)
    }

    /// Verschiebt ausschließlich die Grenze zwischen zwei offenen Bereichen.
    mutating func resize(_ upper: Pane, _ lower: Pane, by delta: CGFloat, in height: CGFloat, panes: [Pane]) {
        let factor = scale(in: height, panes: panes)
        guard factor > 0 else { return }
        let amount = min(weights[lower, default: 0] - 0.001, max(0.001 - weights[upper, default: 0], delta / factor))
        weights[upper, default: 0] += amount
        weights[lower, default: 0] -= amount
    }
}

/// Bereiche untereinander mit Kopfzeile zum Klappen und ziehbaren Trennern dazwischen.
struct PaneStack<Pane: StackPane, Accessory: View, Content: View>: View {
    let panes: [Pane]
    @Binding var layout: PaneLayout<Pane>
    let title: (Pane) -> LocalizedStringKey
    /// Bedienelemente rechts in der Kopfzeile.
    @ViewBuilder let accessory: (Pane) -> Accessory
    @ViewBuilder let content: (Pane) -> Content

    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            VStack(spacing: 0) {
                ForEach(panes, id: \.self) { pane in
                    header(pane)
                    content(pane)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .frame(height: layout.height(of: pane, in: height, panes: panes))
                        .clipped()
                        .allowsHitTesting(layout.isOpen(pane))
                        .accessibilityHidden(!layout.isOpen(pane))
                    if pane != panes.last {
                        separator(after: pane, height: height)
                    }
                }
                Spacer(minLength: 0)
            }
            .onChange(of: PaneLayout<Pane>.space(in: height, panes: panes), initial: true) { _, space in
                layout.space = space
            }
        }
    }

    private func header(_ pane: Pane) -> some View {
        HStack {
            Button {
                layout.toggle(pane)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: layout.isOpen(pane) ? "chevron.down" : "chevron.right")
                        .frame(width: 14)
                    Text(title(pane)).font(.headline)
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(layout.isOpen(pane) ? Text("Ausgeklappt") : Text("Eingeklappt"))
            accessory(pane)
        }
        .padding(.horizontal, 10)
        .frame(height: PaneLayout<Pane>.headerHeight)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 7))
    }

    @ViewBuilder
    private func separator(after pane: Pane, height: CGFloat) -> some View {
        if let next = layout.neighbor(after: pane, panes: panes) {
            PaneDivider { delta in
                layout.resize(pane, next, by: delta, in: height, panes: panes)
            }
        } else {
            Color.clear.frame(height: PaneLayout<Pane>.separatorHeight)
        }
    }
}

/// Relative Mausbewegung im Fenster, unabhängig vom wandernden Trenner.
private struct PaneDivider: View {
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
        .frame(height: 12)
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
