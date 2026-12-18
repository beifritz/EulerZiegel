import SwiftUI
import EulerZiegelCore

/// Zeigt die abweichenden Bereiche eines Prüflaufs; bei Auswahl die fehlenden und überzähligen Ziegel.
struct CheckResultsTable: View {
    let rows: [CheckRow]
    @Binding var selection: CheckRow.ID?
    var isScanning = false

    var body: some View {
        VStack(alignment: .leading) {
            Table(rows, selection: $selection) {
                TableColumn("Bereich") { row in
                    Text("\(row.check.edges.lowerBound.formatted())–\(row.check.edges.upperBound.formatted())").monospacedDigit()
                }
                TableColumn("Bestand") { row in
                    Text(row.check.stored.formatted()).monospacedDigit()
                }
                TableColumn("fehlend") { row in
                    Text(row.check.missing.count.formatted()).monospacedDigit()
                }
                TableColumn("überzählig") { row in
                    Text(row.check.extra.count.formatted()).monospacedDigit()
                }
            }
            .frame(minHeight: 60)
            .overlay {
                if rows.isEmpty && !isScanning {
                    Text("Keine Abweichungen")
                        .foregroundStyle(.secondary)
                        .allowsHitTesting(false)
                }
            }
            if let selection, let row = rows.first(where: { $0.id == selection }) {
                ScrollView { differences(row.check) }
                    .frame(maxHeight: 140)
            }
        }
    }

    /// Ziegel, die nur der Prüfer (fehlend) bzw. nur der Bestand (überzählig) enthält.
    private func differences(_ check: EulerCore.Check) -> some View {
        GroupBox("Abweichungen \(check.edges.lowerBound.formatted())–\(check.edges.upperBound.formatted())") {
            VStack(alignment: .leading, spacing: 4) {
                ForEach([("fehlend", check.missing), ("überzählig", check.extra)], id: \.0) { label, bricks in
                    ForEach(bricks, id: \.self) { brick in
                        Text("\(label): (\(brick.a.formatted()), \(brick.b.formatted()), \(brick.c.formatted()))")
                            .monospacedDigit()
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
            .padding(6)
        }
    }
}

#Preview("Abweichende Prüfbereiche") {
    @Previewable @State var selection: CheckRow.ID?
    let missing = [Brick(a: 240, b: 117, c: 44)].compactMap { $0 }
    let rows = [CheckRow(check: EulerCore.Check(edges: 1...250, stored: [], found: missing))]
    CheckResultsTable(rows: rows, selection: $selection)
        .frame(width: 700, height: 240)
}
