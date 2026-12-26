import Charts
import SwiftUI

/// Kennzahlen der geöffneten Ablage über alle Ergebnisreihen hinweg.
struct StatsView: View {
    let viewModel: StoreViewModel

    var body: some View {
        StoreView(title: "Statistik", viewModel: viewModel) {
            Form {
                Section("Datenbank") {
                    LabeledContent("Pfad", value: viewModel.storeURL?.path ?? "–")
                        .textSelection(.enabled)
                    LabeledContent("Schemaversion", value: SQLiteStore.schemaVersion, format: .number)
                }
                Section("Bestand") {
                    LabeledContent("Reihen", value: viewModel.series.count, format: .number)
                    LabeledContent("Verschiedene primitive Ziegel", value: viewModel.brickCount, format: .number)
                    LabeledContent("Läufe insgesamt", value: viewModel.runs.count, format: .number)
                    LabeledContent("Davon Prüfläufe", value: viewModel.checkRunCount, format: .number)
                    LabeledContent("Übereinstimmende Kanten", value: viewModel.checkedEdgeCount, format: .number)
                }
                if !viewModel.series.isEmpty {
                    CountSeriesSection(viewModel: viewModel)
                    PackageRateSection(viewModel: viewModel)
                }
            }
            .formStyle(.grouped)
        }
    }
}

/// Zählreihe einer wählbaren Reihe: primitive Ziegel mit größter Kante `a ≤ X` bis zur
/// vollständigen Grenze, wie `eulerziegel --stats`.
private struct CountSeriesSection: View {
    let viewModel: StoreViewModel
    @State private var selectedSeries: SQLiteStore.Series.ID?
    @State private var counts: SQLiteStore.CountSeries?

    var body: some View {
        let series = viewModel.series.first { $0.id == selectedSeries } ?? viewModel.series[0]
        Section {
            Picker("Reihe", selection: Binding(get: { series.id }, set: { selectedSeries = $0 })) {
                ForEach(viewModel.series) { item in
                    Text(verbatim: item.name).tag(item.id)
                }
            }
            if let counts {
                LabeledContent("Vollständig bis", value: counts.complete.map { $0.formatted() } ?? "–")
                    .help("Lückenlos ab der Untergrenze abgedeckt; dahinter wird nicht gezählt")
                if series.lowerEdge > 1 {
                    Text("Untergrenze \(series.lowerEdge.formatted()): gezählt werden nur Ziegel mit c ≥ \(series.lowerEdge.formatted()).")
                        .foregroundStyle(.secondary)
                }
                if counts.points.isEmpty {
                    Text("Keine Zählreihe: Die Reihe ist ab ihrer Untergrenze nicht abgedeckt.")
                        .foregroundStyle(.secondary)
                }
                if counts.points.contains(where: { $0.count > 0 }) {
                    CountCurve(counts: counts)
                        .frame(height: 220)
                }
                let exponents = counts.localExponents
                ForEach(Array(counts.points.enumerated()), id: \.element.edge) { index, point in
                    LabeledContent("a ≤ \(point.edge.formatted())") {
                        HStack(spacing: 16) {
                            Text(point.count, format: .number)
                            // Ohne Exponent ein unsichtbarer Platzhalter, damit alle Zeilen einzeilig bleiben.
                            let exponent = exponents[index]
                            Text(verbatim: "α \((exponent ?? 0).formatted(.number.precision(.fractionLength(2))))")
                                .foregroundStyle(.secondary)
                                .opacity(exponent == nil ? 0 : 1)
                                .frame(width: 60, alignment: .trailing)
                        }
                        .monospacedDigit()
                    }
                }
            } else {
                ProgressView().controlSize(.small)
            }
        } header: {
            Text("Zählreihe")
        } footer: {
            Text("Anzahl primitiver Ziegel mit größter Kante a ≤ X, wie eulerziegel --stats. α ist die Steigung der Kurve im doppelt logarithmischen Maßstab zur vorigen Stützstelle: Wüchse N(X) wie c · X^α, bliebe α gleich. Beobachtung an den Daten, kein Beweis.")
                .foregroundStyle(.secondary)
        }
        // Neu lesen bei anderer Reihe oder geändertem Bestand.
        .task(id: [series.id, viewModel.revision]) {
            do {
                let result = try await viewModel.countSeries(series: series)
                guard !Task.isCancelled else { return }
                counts = result
            } catch {
                if !Task.isCancelled { viewModel.errorMessage = error.localizedDescription }
            }
        }
        .onChange(of: series.id) { counts = nil }
    }
}

/// Ziegel/s bzw. Kanten/s je Suchweg über der größten Kante aus `package_times`
/// (Experiment Paketzeiten).
private struct PackageRateSection: View {
    let viewModel: StoreViewModel
    @State private var rates: [SQLiteStore.PackageRate] = []
    @AppStorage("statsPackageRateEdges") private var showsEdges = false

    var body: some View {
        // Der Abschnitt bleibt auch ohne Paketzeiten stehen, damit `task` läuft.
        Section {
            if rates.isEmpty {
                Text("Keine Paketzeiten: Erst Suchläufe ab Schemaversion 10 legen sie ab.")
                    .foregroundStyle(.secondary)
            } else {
                Picker("Rate", selection: $showsEdges) {
                    Text("Ziegel/s").tag(false)
                    Text("Kanten/s").tag(true)
                }
                .pickerStyle(.segmented)
                PackageRateChart(rates: rates, showsEdges: showsEdges)
                    .frame(height: 240)
            }
        } header: {
            Text("Ziegel/s je Suchweg")
        } footer: {
            Text("Je Worker: Rechenzeit der Pakete ohne Wartezeiten, je halbe Zehnerpotenz der größten Kante a; die erste Klasse reicht bis 10.000. Die Paketgröße beeinflusst die Rate.")
                .foregroundStyle(.secondary)
        }
        .task(id: viewModel.revision) {
            do {
                let result = try await viewModel.packageRates()
                guard !Task.isCancelled else { return }
                rates = result
            } catch {
                if !Task.isCancelled { viewModel.errorMessage = error.localizedDescription }
            }
        }
    }
}

/// Raten je Suchweg doppelt logarithmisch; Klassen ohne Fund entfallen bei Ziegel/s.
private struct PackageRateChart: View {
    let rates: [SQLiteStore.PackageRate]
    let showsEdges: Bool

    var body: some View {
        let shown = rates.map { (path: $0.path, edge: Double($0.upperEdge), value: showsEdges ? $0.edgesPerSecond : $0.bricksPerSecond) }
            .filter { $0.value > 0 }
        let label = showsEdges ? String(localized: "Kanten/s") : String(localized: "Ziegel/s")
        let xDomain = CountCurve.decades(shown.map(\.edge))
        let yDomain = CountCurve.decades(shown.map(\.value))
        Chart(Array(shown.enumerated()), id: \.offset) { _, point in
            LineMark(x: .value("Größte Kante a", point.edge), y: .value(label, point.value),
                     series: .value("Suchweg", point.path))
                .foregroundStyle(by: .value("Suchweg", point.path))
            PointMark(x: .value("Größte Kante a", point.edge), y: .value(label, point.value))
                .foregroundStyle(by: .value("Suchweg", point.path))
                .symbolSize(20)
        }
        .chartLegend(position: .bottom, alignment: .leading)
        .chartXScale(domain: xDomain, type: .log)
        .chartYScale(domain: yDomain, type: .log)
        .chartXAxis { CountCurve.axis(CountCurve.powers(xDomain)) }
        .chartYAxis { CountCurve.axis(CountCurve.powers(yDomain)) }
        .chartXAxisLabel("Größte Kante a")
        .chartYAxisLabel(label)
        .accessibilityLabel("Ziegel/s je Suchweg")
    }
}

/// Zählkurve N(X) doppelt logarithmisch mit zwei Referenzkurven: c · X^α mit angepasstem α
/// und c · √X. Im doppelt logarithmischen Maßstab ist jede Potenz eine Gerade; liegen die
/// Punkte auf einer Referenz, passt diese Wachstumsform zu den Daten. Stützstellen ohne Fund
/// entfallen, weil 0 keinen Logarithmus hat.
private struct CountCurve: View {
    let counts: SQLiteStore.CountSeries

    var body: some View {
        let shown = counts.points.filter { $0.count > 0 }
        let edges = shown.map { Double($0.edge) }
        let values = shown.map { Double($0.count) }
        let fits = [counts.powerFit(), counts.powerFit(exponent: 0.5)]
        let ends = [edges.first, edges.last].compactMap { $0 }
        let references = zip(Self.referenceNames(fits), fits).flatMap { name, fit in
            fit.map { fit in ends.map { (name: name, edge: $0, count: fit($0)) } } ?? []
        }
        Chart {
            ForEach(Array(references.enumerated()), id: \.offset) { _, point in
                LineMark(x: .value("Größte Kante X", point.edge), y: .value("Ziegel N(X)", point.count),
                         series: .value("Kurve", point.name))
                    .foregroundStyle(by: .value("Kurve", point.name))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
            ForEach(shown, id: \.edge) { point in
                LineMark(x: .value("Größte Kante X", Double(point.edge)), y: .value("Ziegel N(X)", Double(point.count)),
                         series: .value("Kurve", Self.dataName))
                    .foregroundStyle(by: .value("Kurve", Self.dataName))
                PointMark(x: .value("Größte Kante X", Double(point.edge)), y: .value("Ziegel N(X)", Double(point.count)))
                    .foregroundStyle(by: .value("Kurve", Self.dataName))
                    .symbolSize(30)
            }
        }
        .chartLegend(position: .bottom, alignment: .leading)
        .chartXScale(domain: Self.decades(edges), type: .log)
        .chartYScale(domain: Self.decades(values + references.map(\.count)), type: .log)
        .chartXAxis { Self.axis(Self.powers(Self.decades(edges))) }
        .chartYAxis { Self.axis(Self.powers(Self.decades(values + references.map(\.count)))) }
        .chartXAxisLabel("Größte Kante X")
        .chartYAxisLabel("Ziegel N(X)")
        .accessibilityLabel("Zählkurve")
    }

    private static let dataName = String(localized: "N(X) gezählt")

    /// Legendennamen mit den angepassten Werten, z. B. „0,42 · X^0,61“ und „0,31 · √X“.
    private static func referenceNames(_ fits: [SQLiteStore.CountSeries.PowerFit?]) -> [String] {
        func number(_ value: Double) -> String { value.formatted(.number.precision(.significantDigits(2))) }
        return [fits[0].map { "\(number($0.factor)) · X^\(number($0.exponent))" } ?? "",
                fits[1].map { "\(number($0.factor)) · √X" } ?? ""]
    }

    /// Achsenbereich auf volle Zehnerpotenzen gerundet.
    static func decades(_ values: [Double]) -> ClosedRange<Double> {
        let low = pow(10, floor(log10(values.min() ?? 1)))
        let high = pow(10, ceil(log10(values.max() ?? 10)))
        return low...max(high, low * 10)
    }

    static func powers(_ range: ClosedRange<Double>) -> [Double] {
        stride(from: log10(range.lowerBound), through: log10(range.upperBound), by: 1).map { pow(10, $0) }
    }

    static func axis(_ values: [Double]) -> some AxisContent {
        AxisMarks(values: values) { value in
            AxisGridLine()
            AxisTick()
            AxisValueLabel {
                if let number = value.as(Double.self) {
                    Text(number, format: .number.notation(.compactName))
                }
            }
        }
    }
}

#if DEBUG
#Preview("Statistik ohne Ablage") {
    StatsView(viewModel: StoreViewModel())
        .frame(width: 800, height: 500)
}

#Preview("Statistik mit Beispieldaten") {
    @Previewable @State var model = StoreViewModel()
    StatsView(viewModel: model)
        .frame(width: 900, height: 560)
        .previewStore(model)
}
#endif
