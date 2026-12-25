import Charts
import SwiftUI
import EulerZiegelCore

/// Sektion „Dimensionen“: Größe eines Fundes und aller Funde des Scans bei 1 mm je Kanteneinheit.
///
/// Zeigt den Ist-Stand im Takt `interval`. Der Einzelziegel folgt der Auswahl in der Tabelle,
/// sonst dem bisher größten Fund. Die Größenleiter ist immer sichtbar und zeigt schon vor dem
/// Scan die Reichweite des Bereichs im Profil.
struct DimensionsPane: View {
    let summary: DimensionSummary
    let selected: Brick?
    /// Bereich größter Kanten im Profil.
    let span: ClosedRange<EulerZiegelCore.Edge>
    /// Takt der Anzeige in Millisekunden (500–2.000).
    @Binding var interval: Double

    /// Angezeigter Bereich; folgt dem Profil erst nach einer Ruhepause.
    @State private var shownSpan: ClosedRange<EulerZiegelCore.Edge>?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("Maßstab: 1 mm je Kanteneinheit")
                Spacer()
                Text("Aktualisierung")
                Slider(value: $interval, in: 500...2_000, step: 250)
                    .frame(width: 140)
                    .accessibilityLabel("Aktualisierung")
                    .accessibilityValue(Text(Duration.milliseconds(Int(interval)).formatted(.units(allowed: [.seconds, .milliseconds]))))
                Text(Duration.milliseconds(Int(interval)).formatted(.units(allowed: [.seconds, .milliseconds], width: .narrow)))
                    .monospacedDigit()
                    .frame(width: 56, alignment: .trailing)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            if summary.count == 0 && selected == nil {
                Text("Noch keine Funde in diesem Scan.")
                    .foregroundStyle(.secondary)
            } else {
                HStack(alignment: .top, spacing: 16) {
                    if let brick = selected ?? summary.largest {
                        GroupBox(selected == nil ? "Größter Fund" : "Ausgewählter Ziegel") {
                            SingleBrick(brick: brick)
                        }
                    }
                    if summary.count > 0 {
                        GroupBox("Sammlung") {
                            CollectionSummary(summary: summary)
                        }
                    }
                }
            }
            GroupBox("Größenleiter") {
                SizeLadder(summary: summary, span: shownSpan ?? span)
                    .frame(height: 180)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
        // Beim Tippen im Profil erst nach 0,5 s Ruhe neu zeichnen; `task(id:)` bricht die
        // Wartezeit bei jeder weiteren Änderung ab.
        .task(id: span) {
            guard shownSpan != nil else { shownSpan = span; return }
            do { try await Task.sleep(for: .milliseconds(500)) } catch { return }
            shownSpan = span
        }
    }
}

private struct SingleBrick: View {
    let brick: Brick

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            BrickSketch(brick: brick)
                .frame(width: 110, height: 80)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: [brick.a, brick.b, brick.c].map { DimensionFormat.length(Double($0)) }.joined(separator: " × "))
                let volume = DimensionSummary.volume(of: brick)
                Text("Volumen: \(DimensionFormat.volume(volume))")
                Text(VolumeReference.comparison(volume))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CollectionSummary: View {
    let summary: DimensionSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(summary.count) Ziegel, zusammen \(DimensionFormat.volume(summary.totalVolume))")
            Text(VolumeReference.comparison(summary.totalVolume))
                .foregroundStyle(.secondary)
            Text("Würfel gleichen Volumens: Kante \(DimensionFormat.length(summary.cubeEdge))")
            Text("Gleiches Volumen bedeutet weder gleiche Form noch gleiche Länge.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Vergleichsobjekte als Kurve über ihrem Volumen (logarithmisch) mit einem Zeiger auf das
/// Gesamtvolumen der Sammlung. Der Zeiger läuft nur vorwärts (`DimensionSummary.pointer`).
/// Ein grauer Streifen zeigt die Reichweite eines Einzelziegels im Bereich, von
/// Untergrenze³ bis Obergrenze³ der größten Kante.
private struct SizeLadder: View {
    let summary: DimensionSummary
    let span: ClosedRange<EulerZiegelCore.Edge>

    private static let references = VolumeReference.allCases
    /// Achsenbereich von 1 l bis 10²¹ m³, beschriftet alle drei Zehnerpotenzen.
    private static let domain = 1e-3...1e21
    private static let powers = stride(from: -3.0, through: 21, by: 3).map { pow(10, $0) }

    private static func clamped(_ cubicMeters: Double) -> Double {
        min(max(cubicMeters, domain.lowerBound), domain.upperBound)
    }

    var body: some View {
        let first = Self.references.first?.cubicMeters ?? 1
        let last = Self.references.last?.cubicMeters ?? 1
        let cubic = pow(DimensionFormat.metersPerUnit, 3)
        let total = summary.totalVolume * cubic
        let reach = Self.clamped(pow(Double(span.lowerBound), 3) * cubic)...Self.clamped(pow(Double(span.upperBound), 3) * cubic)
        Chart {
            RectangleMark(xStart: .value("Objekt", -0.4), xEnd: .value("Objekt", Double(Self.references.count) - 0.6),
                          yStart: .value("Volumen", reach.lowerBound), yEnd: .value("Volumen", reach.upperBound))
                .foregroundStyle(.gray.opacity(0.18))
                .annotation(position: .overlay, alignment: .topTrailing) {
                    Text("Einzelziegel im Bereich")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(4)
                }
            ForEach(Array(Self.references.enumerated()), id: \.offset) { index, reference in
                LineMark(x: .value("Objekt", Double(index)), y: .value("Volumen", reference.cubicMeters))
                    .foregroundStyle(.secondary)
                PointMark(x: .value("Objekt", Double(index)), y: .value("Volumen", reference.cubicMeters))
                    .foregroundStyle(.secondary)
            }
            if summary.count > 0 {
                RuleMark(x: .value("Sammlung", summary.pointer))
                    .foregroundStyle(.orange)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                PointMark(x: .value("Sammlung", summary.pointer),
                          y: .value("Volumen", min(max(total, first), last)))
                    .foregroundStyle(.orange)
                    .symbolSize(80)
                    .annotation(position: .leading, alignment: .center, spacing: 6) {
                        Text(DimensionFormat.volume(summary.totalVolume))
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
            }
        }
        // Etwas Rand, damit die äußeren Namen ganz sichtbar bleiben.
        .chartXScale(domain: -0.4...(Double(Self.references.count) - 0.6))
        .chartYScale(domain: Self.domain, type: .log)
        .chartXAxis {
            AxisMarks(values: Array(Self.references.indices).map(Double.init)) { value in
                AxisGridLine()
                AxisValueLabel(anchor: .top) {
                    if let index = value.as(Double.self).map(Int.init), Self.references.indices.contains(index) {
                        // Abwechselnd zwei Zeilen, damit lange Namen sich nicht überdecken.
                        Text(verbatim: index.isMultiple(of: 2) ? Self.references[index].title : "\n" + Self.references[index].title)
                            .font(.caption2)
                            .multilineTextAlignment(.center)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: Self.powers) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let cubicMeters = value.as(Double.self) {
                        Text(DimensionFormat.volume(cubicMeters: cubicMeters))
                            .font(.caption2)
                    }
                }
            }
        }
        // Nur vorwärts animieren; ein neuer Scan setzt den Zeiger ohne Bewegung zurück.
        // Kürzer als der kleinste Takt (0,5 s), damit die Bewegung nie nachläuft.
        .animation(summary.count > 0 ? .easeOut(duration: 0.4) : nil, value: summary.pointer)
        .accessibilityElement()
        .accessibilityLabel("Größenleiter")
        .accessibilityValue(VolumeReference.comparison(summary.totalVolume))
    }
}

/// Schrägbild eines Quaders mit den Proportionen a : b : c (Vorderseite a × b, Tiefe c verkürzt).
private struct BrickSketch: View {
    let brick: Brick

    var body: some View {
        Canvas { context, size in
            let a = Double(brick.a), b = Double(brick.b), c = Double(brick.c)
            // Tiefe unter 45° auf die Hälfte verkürzt.
            let depth = c * 0.5 * 0.7071
            let scale = min(size.width / (a + depth), size.height / (b + depth))
            let w = a * scale, h = b * scale, d = depth * scale
            let origin = CGPoint(x: (size.width - w - d) / 2, y: (size.height + h - d) / 2 + d)
            func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: origin.x + x, y: origin.y - y) }
            let front = Path { path in
                path.addLines([point(0, 0), point(w, 0), point(w, h), point(0, h)])
                path.closeSubpath()
            }
            let top = Path { path in
                path.addLines([point(0, h), point(w, h), point(w + d, h + d), point(d, h + d)])
                path.closeSubpath()
            }
            let side = Path { path in
                path.addLines([point(w, 0), point(w + d, d), point(w + d, h + d), point(w, h)])
                path.closeSubpath()
            }
            context.fill(front, with: .color(.orange.opacity(0.55)))
            context.fill(top, with: .color(.orange.opacity(0.35)))
            context.fill(side, with: .color(.orange.opacity(0.75)))
            for face in [front, top, side] {
                context.stroke(face, with: .color(.primary.opacity(0.6)), lineWidth: 1)
            }
        }
    }
}

#Preview("Dimensionen") {
    var summary = DimensionSummary()
    summary.add([Brick(a: 240, b: 117, c: 44), Brick(a: 275, b: 252, c: 240),
                 Brick(a: 99_988_560, b: 58_793_931, c: 2_868_580)].compactMap { $0 })
    return DimensionsPane(summary: summary, selected: nil, span: 1...100_000_000, interval: .constant(1_000))
        .padding()
        .frame(width: 760)
}

#Preview("Vor dem Scan") {
    DimensionsPane(summary: DimensionSummary(), selected: nil, span: 1_000...1_000_000, interval: .constant(1_000))
        .padding()
        .frame(width: 760)
}
