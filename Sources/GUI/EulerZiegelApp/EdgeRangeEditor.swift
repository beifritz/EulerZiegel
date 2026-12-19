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

    /// Ordnet offene Bereiche ihren ursprünglichen Nummern bis zur nächsten Auswahl zu.
    static func checkNumbers(stored: [ClosedRange<Int>], candidates: [ClosedRange<Int>],
                             available: ClosedRange<Int>) -> [Int] {
        let eligible = Set(candidates)
        return available.filter { eligible.contains(stored[$0 - 1]) }
    }

    /// Wählt die bewegliche Grenze nach der Zahl tatsächlich anstehender Bereiche.
    static func checkBoundary(count: Int, numbers: [Int], fromEnd: Bool) -> Int? {
        guard !numbers.isEmpty else { return nil }
        let amount = min(numbers.count, max(1, count))
        return numbers[fromEnd ? numbers.count - amount : amount - 1]
    }

    /// Im Blockraster beginnt die logarithmische Skala mit einem ganzen Block.
    /// Bei 1-2-5 liegt die Mitte der freien Skala bei rund 30 Prozent.
    static func position(of edge: EulerZiegelCore.Edge, raster: EdgeRaster, rangeSize: Int) -> Double {
        let value = Double(max(1, min(edge, maximum)))
        let size = Double(max(1, min(rangeSize, maximum)))
        switch raster {
        case .free: return log(value) / log(Double(maximum))
        case .decades: return pow(log(value) / log(Double(maximum)), 1.75)
        case .rangeSize: return log1p((value - 1) / size) / log1p(Double(maximum - 1) / size)
        }
    }

    /// Umkehrung der Reglerskala vor dem Einrasten.
    static func edge(at position: Double, raster: EdgeRaster, rangeSize: Int) -> EulerZiegelCore.Edge {
        let fraction = min(1, max(0, position))
        let size = Double(max(1, min(rangeSize, maximum)))
        let value: Double
        switch raster {
        case .free: value = exp(fraction * log(Double(maximum)))
        case .decades: value = exp(pow(fraction, 1 / 1.75) * log(Double(maximum)))
        case .rangeSize: value = 1 + size * expm1(fraction * log1p(Double(maximum - 1) / size))
        }
        return max(1, min(maximum, Int(value.rounded())))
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
        case .rangeSize:
            let size = max(1, min(rangeSize, maximum))
            let blocks = max(isStart ? 0 : 1, ((isStart ? edge - 1 : edge) + size / 2) / size)
            return min(maximum, isStart ? blocks * size + 1 : blocks * size)
        }
    }
}

extension EdgeScale {
    /// Im Prüfmodus belegt jeder gespeicherte Bereich einen gleich breiten Abschnitt.
    /// So bleiben auch kleine Batches neben Lücken und großen Batches erreichbar.
    static func storedSelection(_ numbers: ClosedRange<Int>, current: RunProfile.EdgeRange,
                                position: Double, isStart: Bool) -> RunProfile.EdgeRange {
        let boundary = Int((min(1, max(0, position)) * Double(numbers.count)).rounded())
        let number = numbers.lowerBound + boundary - (isStart ? 0 : 1)
        let start = min(numbers.upperBound, max(numbers.lowerBound, current.start))
        let end = min(numbers.upperBound, max(numbers.lowerBound, current.end))
        return isStart ? .init(start: min(number, end), end: end)
                       : .init(start: start, end: max(number, start))
    }
}

/// Zwei Schieber auf der logarithmischen Scan-Skala oder den Grenzen des Bestands.
struct LogRangeSlider: View {
    @Binding var range: RunProfile.EdgeRange
    let raster: EdgeRaster
    let rangeSize: Int
    var numbers: ClosedRange<Int>?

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
                if let numbers {
                    range = EdgeScale.storedSelection(numbers, current: range, position: position, isStart: isStart)
                    return
                }
                let raw = EdgeScale.edge(at: position, raster: raster, rangeSize: rangeSize)
                let edge = EdgeScale.snap(raw, raster: raster, rangeSize: rangeSize, isStart: isStart)
                let size = max(1, min(rangeSize, EdgeScale.maximum))
                if isStart {
                    let end = max(1, min(range.end, EdgeScale.maximum))
                    let limit = raster == .rangeSize ? (end - 1) / size * size + 1 : end
                    range.start = min(edge, limit)
                } else {
                    let start = max(1, min(range.start, EdgeScale.maximum))
                    let limit = raster == .rangeSize ? ((start - 1) / size + 1) * size : start
                    range.end = min(EdgeScale.maximum, max(edge, limit))
                }
            }.onEnded { _ in draggingStart = nil })
        }
        .frame(height: 28)
    }

    private func position(isStart: Bool) -> CGFloat {
        guard let numbers else {
            return CGFloat(EdgeScale.position(of: isStart ? range.start : range.end, raster: raster, rangeSize: rangeSize))
        }
        let number = min(numbers.upperBound, max(numbers.lowerBound, isStart ? range.start : range.end))
        return CGFloat(number - numbers.lowerBound + (isStart ? 0 : 1)) / CGFloat(numbers.count)
    }

    private func handle(at x: CGFloat) -> some View {
        Circle()
            .fill(.white)
            .shadow(radius: 1)
            .frame(width: thumb, height: thumb)
            .offset(x: x)
    }
}

/// Bereichsauswahl des Profils: Liste der Bereiche, Regler und Felder für den gewählten Bereich.
///
/// Reihenfolge, Überlappung und Grenzen prüft der Core beim Start wie bei `--ranges`.
struct EdgeRangeEditor: View {
    @Binding var ranges: [RunProfile.EdgeRange]
    let rangeSize: Int
    var storedRanges: [ClosedRange<Int>] = []
    /// nil zählt beim erneuten Prüfen alle Nummern, eine leere Liste zählt keine.
    var candidates: [ClosedRange<Int>]?
    @State private var fromEnd = false
    @State private var selection = 0
    @State private var raster: EdgeRaster = .decades

    /// Beim Prüfen begrenzen die benachbarten Auswahlen den beweglichen Abschnitt.
    private var selectableNumbers: ClosedRange<Int>? {
        guard !storedRanges.isEmpty, ranges.indices.contains(selection) else { return nil }
        let previous = selection > 0 ? max(0, ranges[selection - 1].end) : 0
        let next = selection + 1 < ranges.count ? ranges[selection + 1].start : storedRanges.count + 1
        guard previous < storedRanges.count, next > previous + 1 else { return nil }
        return (previous + 1)...min(storedRanges.count, next - 1)
    }

    var body: some View {
        if storedRanges.isEmpty {
            Picker("Raster", selection: $raster) {
                ForEach(EdgeRaster.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
        } else {
            Text(candidates == nil
                 ? "Nummeriert nach aufsteigender Kante, ohne Lücken."
                 : "Anzahl zählt nur Bereiche, die dieser Prüfer noch nicht bestanden hat.")
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(.secondary)
        }
        ForEach(ranges.indices, id: \.self) { index in
            HStack {
                Image(systemName: index == selection ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(index == selection ? Color.accentColor : .secondary)
                Text("\(ranges[index].start.formatted()) – \(ranges[index].end.formatted())")
                    .monospacedDigit()
                Spacer()
                if storedRanges.isEmpty {
                    let count = max(0, Double(ranges[index].end) - Double(ranges[index].start) + 1)
                    Text("\(count, format: .number.notation(.compactName)) Kanten")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                } else if ranges[index].start > 0, ranges[index].end <= storedRanges.count,
                          ranges[index].start <= ranges[index].end {
                    let first = storedRanges[ranges[index].start - 1]
                    let last = storedRanges[ranges[index].end - 1]
                    Text("Kanten \(first.lowerBound) – \(last.upperBound)")
                        .foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { selection = index }
        }
        if ranges.indices.contains(selection) {
            let available = selectableNumbers
            if storedRanges.isEmpty || available != nil {
                LogRangeSlider(range: $ranges[selection], raster: raster, rangeSize: rangeSize, numbers: available)
            }
            if raster == .rangeSize && ranges[selection].end <= rangeSize {
                Text("Im ersten Block ist nur Start 1 möglich. Für andere Werte „frei“ wählen oder die Bereichsgröße verkleinern.")
                    .foregroundStyle(.secondary)
            }
            if let available, available.contains(ranges[selection].start),
               available.contains(ranges[selection].end), ranges[selection].start <= ranges[selection].end {
                HStack {
                    Picker("Zählen", selection: $fromEnd) {
                        Text("Vom Start →").tag(false)
                        Text("← Vom Ende").tag(true)
                    }
                    .pickerStyle(.segmented)
                    Button("Ganzer Abschnitt") {
                        ranges[selection] = .init(start: available.lowerBound, end: available.upperBound)
                    }
                    .help("Bis zu den benachbarten Auswahlen erweitern. Bestandene Bereiche bleiben bei ausgeschalteter Wiederholung ausgenommen.")
                }
            }
            HStack {
                TextField(storedRanges.isEmpty ? "Start" : "Von Nr.", value: $ranges[selection].start, format: .number)
                TextField(storedRanges.isEmpty ? "Ende" : "Bis Nr.", value: $ranges[selection].end, format: .number)
                if let available, available.contains(ranges[selection].start),
                   available.contains(ranges[selection].end), ranges[selection].start <= ranges[selection].end {
                    let range = $ranges[selection]
                    let limits = fromEnd ? available.lowerBound...range.wrappedValue.end
                                         : range.wrappedValue.start...available.upperBound
                    let numbers = candidates.map {
                        EdgeScale.checkNumbers(stored: storedRanges, candidates: $0, available: limits)
                    }
                    let maximum = numbers?.count ?? limits.count
                    let count = Binding<Int>(
                        get: {
                            let current = range.wrappedValue
                            return numbers?.count { $0 >= current.start && $0 <= current.end }
                                ?? (current.end - current.start + 1)
                        },
                        set: { value in
                            let offset = min(maximum, max(1, value)) - 1
                            guard maximum > 0 else { return }
                            let boundary = numbers.flatMap {
                                EdgeScale.checkBoundary(count: value, numbers: $0, fromEnd: fromEnd)
                            } ?? (fromEnd ? limits.upperBound - offset : limits.lowerBound + offset)
                            if fromEnd { range.wrappedValue.start = boundary }
                            else { range.wrappedValue.end = boundary }
                        }
                    )
                    TextField(candidates == nil ? "Anzahl (alle)" : "Anzahl (offen)", value: count, format: .number)
                        .id(candidates == nil)
                        .disabled(maximum == 0)
                    Stepper("Anzahl", value: count, in: min(1, count.wrappedValue)...maximum)
                        .labelsHidden()
                        .disabled(maximum == 0)
                }
            }
        }
        HStack {
            Button("Bereich hinzufügen", systemImage: "plus") { add() }
                .disabled((ranges.map(\.end).max() ?? 0) >= (storedRanges.isEmpty ? EdgeScale.maximum : storedRanges.count))
            Button("Entfernen", systemImage: "minus") { remove() }
                .disabled(ranges.count <= 1)
            Spacer()
            Text("1 … \(storedRanges.isEmpty ? EdgeScale.maximum : storedRanges.count)").font(.caption).foregroundStyle(.secondary)
        }
        // Im Prüfmodus bezeichnet die Liste Nummern, beim Scan Kanten.
        LabeledContent("Als Text") {
            TextField("Als Text", value: $ranges, format: RunProfile.EdgeRangeListFormat(), prompt: storedRanges.isEmpty ? Text("1-1000,5001-6000") : Text("1-3,5"))
                .labelsHidden()
                .onChange(of: ranges.count) { selection = min(selection, max(0, ranges.count - 1)) }
        }
    }

    /// Fügt den nächsten Bestandsbereich oder beim Scan einen neuen Block an.
    private func add() {
        let previous = ranges.map(\.end).max() ?? 0
        if !storedRanges.isEmpty {
            guard previous >= 0, previous < storedRanges.count else { return }
            ranges.append(.init(start: previous + 1, end: previous + 1))
            selection = ranges.count - 1
            return
        }
        let start = max(0, min(EdgeScale.maximum - 1, previous)) + 1
        let end = min(EdgeScale.maximum, start + max(1, min(rangeSize, EdgeScale.maximum)) - 1)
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
        Section("Bereiche (größte Kante)") {
            EdgeRangeEditor(ranges: $ranges, rangeSize: 1_000_000)
        }
    }
    .formStyle(.grouped)
    .frame(width: 560, height: 520)
}

#Preview("Prüfbereiche mit Lücke") {
    @Previewable @State var ranges = [RunProfile.EdgeRange(start: 2, end: 3)]
    Form {
        Section("Prüfauswahl nach Bereichsnummer") {
            EdgeRangeEditor(ranges: $ranges, rangeSize: 10_000,
                            storedRanges: [1...300_000, 300_001...500_000, 800_001...2_000_000])
        }
    }
    .formStyle(.grouped)
    .frame(width: 720, height: 360)
}
