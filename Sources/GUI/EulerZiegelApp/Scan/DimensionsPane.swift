import SwiftUI
import EulerZiegelCore

/// Bereich „Dimensionen“ der Scan-Ansicht: scrollbar, mit dem Stand des Scans.
struct DimensionsScanPane: View {
    let viewModel: ScanViewModel

    var body: some View {
        ScrollView {
            DimensionsPane(summary: viewModel.dimensions, selected: viewModel.selectedBrick)
                .padding(10)
        }
    }
}

/// Inhalt von „Dimensionen“: Skizze eines Ziegels mit Kanten und Flächendiagonalen, dazu seine
/// Maße bei 1 mm je Kanteneinheit und ein Vergleichsobjekt für sein Volumen.
///
/// Folgt der Auswahl in der Tabelle, sonst dem bisher größten Fund, den `ScanViewModel` im Takt
/// `DisplayCadence.activity` übernimmt.
struct DimensionsPane: View {
    let summary: DimensionSummary
    let selected: Brick?

    var body: some View {
        if let brick = selected ?? summary.largest {
            let row = BrickRow(brick: brick)
            let volume = DimensionSummary.volume(of: brick)
            HStack(alignment: .top, spacing: 16) {
                BrickSketch(brick: brick)
                    .frame(width: 220, height: 150)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(selected == nil ? "Größter Fund" : "Ausgewählter Ziegel").font(.headline)
                    Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 4) {
                        GridRow {
                            Text("Kanten").foregroundStyle(.secondary)
                            Text(verbatim: "a \(row.a.formatted()) · b \(row.b.formatted()) · c \(row.c.formatted())")
                        }
                        GridRow {
                            Text("Flächendiagonalen").foregroundStyle(.secondary)
                            // Ganzzahlig bei jedem Euler-Ziegel; die Näherung wird nur gerundet.
                            Text(verbatim: [("ab", row.faceDiagonalAB), ("ac", row.faceDiagonalAC), ("bc", row.faceDiagonalBC)]
                                .map { "\($0.0) \(Int($0.1.rounded()).formatted())" }.joined(separator: " · "))
                        }
                        GridRow {
                            Text("Maße").foregroundStyle(.secondary)
                            Text(verbatim: [row.a, row.b, row.c].map { DimensionFormat.length(Double($0)) }.joined(separator: " × "))
                        }
                        GridRow {
                            Text("Volumen").foregroundStyle(.secondary)
                            Text(verbatim: "\(DimensionFormat.volume(volume)) · \(VolumeReference.comparison(volume))")
                        }
                    }
                    Text("Maßstab: 1 mm je Kanteneinheit")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
        } else {
            Text("Noch keine Funde in diesem Scan.")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Schrägbild eines Quaders mit den Proportionen a : b : c (Vorderseite a × b, Tiefe c verkürzt),
/// mit den Kanten a, b, c und gestrichelten Flächendiagonalen.
private struct BrickSketch: View {
    let brick: Brick

    var body: some View {
        Canvas { context, size in
            let a = Double(brick.a), b = Double(brick.b), c = Double(brick.c)
            // Rand für die Kantenbuchstaben.
            let margin = 16.0
            // Tiefe unter 45° auf die Hälfte verkürzt.
            let depth = c * 0.5 * 0.7071
            let scale = min((size.width - 2 * margin) / (a + depth), (size.height - 2 * margin) / (b + depth))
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
            // Flächendiagonalen ab (vorn), ac (oben), bc (seitlich); alle enden vorn oben rechts.
            let diagonals = Path { path in
                path.move(to: point(0, 0)); path.addLine(to: point(w, h))
                path.move(to: point(d, h + d)); path.addLine(to: point(w, h))
                path.move(to: point(w + d, d)); path.addLine(to: point(w, h))
            }
            context.stroke(diagonals, with: .color(.primary.opacity(0.7)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            let labels = [("a", CGPoint(x: point(w / 2, 0).x, y: point(0, 0).y + 9)),
                          ("b", CGPoint(x: point(0, 0).x - 9, y: point(0, h / 2).y)),
                          ("c", CGPoint(x: point(w + d / 2, 0).x + 9, y: point(0, d / 2).y))]
            for (text, position) in labels {
                context.draw(Text(verbatim: text).font(.caption.italic()).foregroundStyle(.secondary), at: position)
            }
        }
    }
}

#Preview("Dimensionen") {
    var summary = DimensionSummary()
    summary.add([Brick(a: 240, b: 117, c: 44), Brick(a: 275, b: 252, c: 240)].compactMap { $0 })
    return DimensionsPane(summary: summary, selected: nil)
        .padding()
        .frame(width: 720)
}

#Preview("Vor dem Scan") {
    DimensionsPane(summary: DimensionSummary(), selected: nil)
        .padding()
        .frame(width: 720)
}
