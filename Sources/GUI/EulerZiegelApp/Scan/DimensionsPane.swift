import SwiftUI
import EulerZiegelCore

/// Sektion „Dimensionen“: Größe eines Fundes und aller Funde des Scans bei 1 mm je Kanteneinheit.
///
/// Der Einzelziegel folgt der Auswahl in der Tabelle, sonst dem zuletzt empfangenen Fund.
struct DimensionsPane: View {
    let summary: DimensionSummary
    let selected: Brick?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Maßstab: 1 mm je Kanteneinheit")
                .font(.caption)
                .foregroundStyle(.secondary)
            if summary.count == 0 && selected == nil {
                Text("Noch keine Funde in diesem Scan.")
                    .foregroundStyle(.secondary)
            } else {
                HStack(alignment: .top, spacing: 16) {
                    if let brick = selected ?? summary.latest {
                        GroupBox(selected == nil ? "Letzter Fund" : "Ausgewählter Ziegel") {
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
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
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
            if let largest = summary.largest {
                Text("Größter Ziegel: \(largest.a, format: .number) × \(largest.b, format: .number) × \(largest.c, format: .number), \(DimensionFormat.volume(DimensionSummary.volume(of: largest)))")
            }
            Text("Gleiches Volumen bedeutet weder gleiche Form noch gleiche Länge.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
    return DimensionsPane(summary: summary, selected: nil)
        .padding()
        .frame(width: 760)
}
