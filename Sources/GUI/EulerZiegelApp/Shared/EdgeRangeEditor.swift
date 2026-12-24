import SwiftUI
import EulerZiegelCore

/// Einrasten der Bereichsgrenzen beim Ziehen am Regler.
enum EdgeRaster: Hashable, CaseIterable {
    /// Kein Einrasten.
    case free
    /// Runde Werte 1, 2, 5 je Dekade.
    case decades

    var title: LocalizedStringKey {
        switch self {
        case .free: "frei"
        case .decades: "1-2-5"
        }
    }
}

/// Logarithmische Skala größter Kanten von 1 bis `EulerCore.maximumEdge` mit Einrasten.
enum EdgeScale {
    static let maximum = EulerCore.maximumEdge

    /// Bei 1-2-5 liegt die Mitte der freien Skala bei rund 30 Prozent.
    static func position(of edge: EulerZiegelCore.Edge, raster: EdgeRaster) -> Double {
        let value = Double(max(1, min(edge, maximum)))
        switch raster {
        case .free: return log(value) / log(Double(maximum))
        case .decades: return pow(log(value) / log(Double(maximum)), 1.75)
        }
    }

    /// Umkehrung der Reglerskala vor dem Einrasten.
    static func edge(at position: Double, raster: EdgeRaster) -> EulerZiegelCore.Edge {
        let fraction = min(1, max(0, position))
        let value: Double
        switch raster {
        case .free: value = exp(fraction * log(Double(maximum)))
        case .decades: value = exp(pow(fraction, 1 / 1.75) * log(Double(maximum)))
        }
        return max(1, min(maximum, Int(value.rounded())))
    }

    /// Rastet eine Grenze ein.
    /// - Parameters:
    ///   - edge: Ungerasterte Kante.
    ///   - raster: Rasterart.
    /// - Returns: Eingerastete Kante zwischen 1 und `maximum`.
    static func snap(_ edge: EulerZiegelCore.Edge, raster: EdgeRaster) -> EulerZiegelCore.Edge {
        switch raster {
        case .free:
            return edge
        case .decades:
            // Nächster Wert aus {1, 2, 5}·10^k im logarithmischen Abstand.
            let target = log(Double(max(1, edge)))
            // Die Core-Grenze ist der letzte Rastpunkt oberhalb der letzten vollen Dekade.
            var best = maximum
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
        }
    }
}

/// Zwei Schieber auf der logarithmischen Skala größter Kanten.
struct LogRangeSlider: View {
    @Binding var range: RunProfile.EdgeRange
    let raster: EdgeRaster

    @State private var draggingStart: Bool?
    private let thumb: CGFloat = 16

    var body: some View {
        GeometryReader { geometry in
            let width = max(1, geometry.size.width - thumb)
            let lower = position(isStart: true) * width
            let upper = position(isStart: false) * width
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary).frame(height: 4)
                    .padding(.horizontal, thumb / 2)
                Capsule().fill(Color.accentColor).frame(width: max(0, upper - lower), height: 4)
                    .offset(x: lower + thumb / 2)
                handle(at: lower)
                handle(at: upper)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 1).onChanged { value in
                // Die Geste gehört zum festen Balken. Auch überlappende Griffe
                // lassen sich durch Ziehen nach links bzw. rechts trennen.
                let origin = value.startLocation.x - thumb / 2
                let isStart = draggingStart ?? (abs(upper - lower) < 1
                    ? value.translation.width < 0
                    : abs(origin - lower) < abs(origin - upper))
                draggingStart = isStart
                let position = Double((value.location.x - thumb / 2) / width)
                let edge = EdgeScale.snap(EdgeScale.edge(at: position, raster: raster), raster: raster)
                if isStart {
                    range.start = min(edge, max(1, min(range.end, EdgeScale.maximum)))
                } else {
                    range.end = min(EdgeScale.maximum, max(edge, max(1, min(range.start, EdgeScale.maximum))))
                }
            }.onEnded { _ in draggingStart = nil })
        }
        .frame(height: 28)
    }

    private func position(isStart: Bool) -> CGFloat {
        CGFloat(EdgeScale.position(of: isStart ? range.start : range.end, raster: raster))
    }

    private func handle(at x: CGFloat) -> some View {
        Circle()
            .fill(.white)
            .shadow(radius: 1)
            .frame(width: thumb, height: thumb)
            .offset(x: x)
    }
}

/// Bereichsauswahl größter Kanten für Scan und Prüfung: Liste der Bereiche, Regler und Felder für den gewählten Bereich.
///
/// Reihenfolge, Überlappung und Grenzen prüft der Core bzw. der Prüfplan beim Start wie bei `--ranges`.
struct EdgeRangeEditor: View {
    @Binding var ranges: [RunProfile.EdgeRange]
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
                let interval = ranges[index]
                if interval.start > 0, interval.start <= interval.end, interval.end <= EdgeScale.maximum {
                    Text("Kanten \(interval.start) – \(interval.end)")
                    Spacer()
                    Text("Anzahl: \(interval.end - interval.start + 1)").foregroundStyle(.secondary)
                } else {
                    Text("Bereich ungültig")
                }
            }
            .monospacedDigit()
            .contentShape(Rectangle())
            .onTapGesture { selection = index }
        }
        if ranges.indices.contains(selection) {
            LogRangeSlider(range: $ranges[selection], raster: raster)
            HStack {
                TextField("Start", value: $ranges[selection].start, format: .number)
                TextField("Ende", value: $ranges[selection].end, format: .number)
            }
        }
        HStack {
            Button("Bereich hinzufügen", systemImage: "plus") { add() }
                .disabled((ranges.map(\.end).max() ?? 0) >= EdgeScale.maximum)
            Button("Entfernen", systemImage: "minus") { remove() }
                .disabled(ranges.count <= 1)
            Spacer()
            Text("1 … \(EdgeScale.maximum)").font(.caption).foregroundStyle(.secondary)
        }
        LabeledContent("Als Text") {
            TextField("Als Text", value: $ranges, format: RunProfile.EdgeRangeListFormat(), prompt: Text("1-1000,5001-6000"))
                .labelsHidden()
                .onChange(of: ranges.count) { selection = min(selection, max(0, ranges.count - 1)) }
        }
    }

    /// Fügt hinter dem letzten Bereich einen Bereich bis zum nächsten 1-2-5-Wert an.
    private func add() {
        let previous = ranges.map(\.end).max() ?? 0
        let start = max(0, min(EdgeScale.maximum - 1, previous)) + 1
        let end = max(start, EdgeScale.snap(min(EdgeScale.maximum, 2 * start), raster: .decades))
        ranges.append(RunProfile.EdgeRange(start: start, end: end))
        selection = ranges.count - 1
    }

    private func remove() {
        guard ranges.count > 1, ranges.indices.contains(selection) else { return }
        ranges.remove(at: selection)
        selection = min(selection, ranges.count - 1)
    }
}

#Preview("Bereichseditor") {
    @Previewable @State var ranges = [RunProfile.EdgeRange(start: 1, end: 1_000_000),
                                      RunProfile.EdgeRange(start: 5_000_001, end: 6_000_000)]
    Form {
        Section("Auswahl (größte Kante)") {
            EdgeRangeEditor(ranges: $ranges)
        }
    }
    .formStyle(.grouped)
    .frame(width: 560, height: 520)
}
