import SwiftUI
import EulerZiegelCore

/// Eigenschaften der gewählten Zeile; Diagonalen sind ausdrücklich Näherungen.
struct BrickDetails: View {
    let row: BrickRow

    var body: some View {
        GroupBox("Ziegeldetails") {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Kanten: \(row.a, format: .number) × \(row.b, format: .number) × \(row.c, format: .number)")
                    Text("Form a:b:c ≈ 1 : \(row.relativeB.formatted(.number.precision(.fractionLength(6)))) : \(row.relativeC.formatted(.number.precision(.fractionLength(6))))")
                    Text("Volumen: \(row.volume.formatted(.number.precision(.fractionLength(0))))")
                    DisclosureGroup("Diagonalen (Näherungswerte)") {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ab ≈ \(row.faceDiagonalAB.formatted(.number.precision(.fractionLength(6))))")
                            Text("ac ≈ \(row.faceDiagonalAC.formatted(.number.precision(.fractionLength(6))))")
                            Text("bc ≈ \(row.faceDiagonalBC.formatted(.number.precision(.fractionLength(6))))")
                            Text("Raumdiagonale ≈ \(row.spaceDiagonal.formatted(.number.precision(.fractionLength(6))))")
                            Text("Gerundete Werte belegen keine Ganzzahligkeit.")
                                .font(.caption)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
            }
            .frame(maxHeight: 180)
        }
    }
}

#Preview("Ziegeldetails") {
    if let brick = Brick(a: 240, b: 117, c: 44) {
        BrickDetails(row: BrickRow(brick: brick))
            .frame(width: 420, height: 320)
    }
}
