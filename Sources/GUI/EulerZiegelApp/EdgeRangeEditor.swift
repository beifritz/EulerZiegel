import SwiftUI
import EulerZiegelCore

/// Einrasten der Bereichsgrenzen beim Ziehen am Regler.
enum EdgeRaster: Hashable, CaseIterable {
    /// Kein Einrasten.
    case free
    /// Runde Werte 1, 2, 5 je Dekade.
    case decades
    /// Grenzen auf Vielfachen der Bereichsgröße (Start `k·n + 1`, Ende `k·n`).
    case rangeSize

    var title: LocalizedStringKey {
        switch self {
        case .free: "frei"
        case .decades: "1-2-5"
        case .rangeSize: "Bereichsgröße"
        }
    }
}

/// Logarithmische Skala größter Kanten von 1 bis `EulerCore.maximumEdge` mit Einrasten.
enum EdgeScale {
    static let maximum = EulerCore.maximumEdge

    /// Position 0…1 auf dem Balken für eine Kante.
    static func position(of edge: EulerZiegelCore.Edge) -> Double {
        log(Double(max(1, min(edge, maximum)))) / log(Double(maximum))
    }

    /// Kante zur Position 0…1, ungerastert.
    static func edge(at position: Double) -> EulerZiegelCore.Edge {
        let value = exp(min(1, max(0, position)) * log(Double(maximum)))
        return max(1, min(maximum, EulerZiegelCore.Edge(value.rounded())))
    }

    /// Rastet eine Grenze ein.
    /// - Parameters:
    ///   - edge: Ungerasterte Kante.
    ///   - raster: Rasterart.
    ///   - rangeSize: Bereichsgröße für `.rangeSize`.
    ///   - isStart: Startgrenze (`k·n + 1`) statt Endgrenze (`k·n`).
    /// - Returns: Eingerastete Kante zwischen 1 und `maximum`.
    static func snap(_ edge: EulerZiegelCore.Edge, raster: EdgeRaster, rangeSize: Int, isStart: Bool) -> EulerZiegelCore.Edge {
        switch raster {
        case .free:
            return edge
        case .decades:
            // Nächster Wert aus {1, 2, 5}·10^k im logarithmischen Abstand.
            let target = log(Double(max(1, edge)))
            var best: EulerZiegelCore.Edge = 1
            var power: EulerZiegelCore.Edge = 1
            while power <= maximum {
                for factor in [1, 2, 5] where power <= maximum / EulerZiegelCore.Edge(factor) {
                    let candidate = power * EulerZiegelCore.Edge(factor)
                    if abs(log(Double(candidate)) - target) < abs(log(Double(best)) - target) { best = candidate }
                }
                guard power <= maximum / 10 else { break }
                power *= 10
            }
            return best
        case .rangeSize:
            let size = EulerZiegelCore.Edge(max(1, rangeSize))
            let blocks = max(isStart ? 0 : 1, ((isStart ? edge - 1 : edge) + size / 2) / size)
            return min(maximum, isStart ? blocks * size + 1 : blocks * size)
        }
    }
}

/// Balken mit zwei Schiebern für Start und Ende eines Bereichs auf logarithmischer Skala.
struct LogRangeSlider: View {
    @Binding var range: RunProfile.EdgeRange
    let raster: EdgeRaster
    let rangeSize: Int

    private let thumb: CGFloat = 16

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width - thumb
            let lower = CGFloat(EdgeScale.position(of: range.start)) * width
            let upper = CGFloat(EdgeScale.position(of: range.end)) * width
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary).frame(height: 4)
                    .padding(.horizontal, thumb / 2)
                Capsule().fill(Color.accentColor).frame(width: max(0, upper - lower), height: 4)
                    .offset(x: lower + thumb / 2)
                handle(at: lower, width: width, isStart: true)
                handle(at: upper, width: width, isStart: false)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: 28)
    }

    private func handle(at x: CGFloat, width: CGFloat, isStart: Bool) -> some View {
        Circle()
            .fill(.white)
            .shadow(radius: 1)
            .frame(width: thumb, height: thumb)
            .offset(x: x)
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .local).onChanged { value in
                let position = Double((value.location.x - thumb / 2) / max(width, 1))
                let edge = EdgeScale.snap(EdgeScale.edge(at: position), raster: raster, rangeSize: rangeSize, isStart: isStart)
                if isStart {
                    range.start = min(edge, range.end)
                } else {
                    range.end = max(edge, range.start)
                }
            })
            .help(isStart ? "Start" : "Ende")
    }
}

/// Bereichsauswahl des Profils: Liste der Bereiche, Regler und Felder für den gewählten Bereich.
///
/// Reihenfolge, Überlappung und Grenzen prüft der Core beim Start wie bei `--ranges`.
struct EdgeRangeEditor: View {
    @Binding var ranges: [RunProfile.EdgeRange]
    let rangeSize: Int
    @State private var selection = 0
    @State private var raster: EdgeRaster = .decades

    var body: some View {
        Picker("Raster", selection: $raster) {
            ForEach(EdgeRaster.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        .pickerStyle(.segmented)
        ForEach(ranges.indices, id: \.self) { index in
            HStack {
                Image(systemName: index == selection ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(index == selection ? Color.accentColor : .secondary)
                Text("\(ranges[index].start.formatted()) – \(ranges[index].end.formatted())")
                    .monospacedDigit()
                Spacer()
                Text("\(Double(ranges[index].end - ranges[index].start + 1), format: .number.notation(.compactName)) Kanten")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .contentShape(Rectangle())
            .onTapGesture { selection = index }
        }
        if ranges.indices.contains(selection) {
            LogRangeSlider(range: $ranges[selection], raster: raster, rangeSize: rangeSize)
            HStack {
                TextField("Start", value: $ranges[selection].start, format: .number)
                TextField("Ende", value: $ranges[selection].end, format: .number)
            }
        }
        HStack {
            Button("Bereich hinzufügen", systemImage: "plus") { add() }
            Button("Entfernen", systemImage: "minus") { remove() }
                .disabled(ranges.count <= 1)
            Spacer()
            Text("1 … \(EdgeScale.maximum.formatted())").font(.caption).foregroundStyle(.secondary)
        }
        // Bereiche auch als Text wie bei `--ranges`; ungültige Eingaben werden verworfen.
        LabeledContent("Als Text") {
            TextField("Als Text", value: $ranges, format: RunProfile.EdgeRangeListFormat(), prompt: Text("1-1000,5001-6000"))
                .labelsHidden()
        }
    }

    /// Neuer Bereich direkt hinter dem letzten, eine Bereichsgröße lang.
    private func add() {
        let start = min(EdgeScale.maximum, (ranges.map(\.end).max() ?? 0) + 1)
        let end = min(EdgeScale.maximum, start + EulerZiegelCore.Edge(max(1, rangeSize)) - 1)
        ranges.append(RunProfile.EdgeRange(start: start, end: end))
        selection = ranges.count - 1
    }

    private func remove() {
        guard ranges.count > 1, ranges.indices.contains(selection) else { return }
        ranges.remove(at: selection)
        selection = min(selection, ranges.count - 1)
    }
}
