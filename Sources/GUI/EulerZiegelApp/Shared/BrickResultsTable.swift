import SwiftUI
import EulerZiegelCore

/// Zeigt die gefundenen Ziegel mit numerischer Sortierung über die Spaltenköpfe.
///
/// „Nr.“ ist die Zeilennummer in der aktuellen Sortierung über alle Seiten.
struct BrickResultsTable: View {
    let rows: [BrickRow]
    @Binding var selectedBrick: Brick?
    @Binding var sortOrder: [KeyPathComparator<BrickRow>]
    var isScanning = false
    var minimumTableHeight: CGFloat = 180
    @State private var pageIndex = 0

    var body: some View {
        let page = ResultPage(count: rows.count, requestedIndex: pageIndex)
        let pageRows = Array(rows[page.range])
        // Erste Position je Ziegel; doppelte Zeilen dürfen die Ansicht nicht abbrechen.
        let numbers = Dictionary(pageRows.enumerated().map { ($1.id, page.range.lowerBound + $0 + 1) },
                                 uniquingKeysWith: { first, _ in first })
        VStack {
            Table(pageRows, selection: $selectedBrick, sortOrder: $sortOrder) {
                TableColumn("Nr.") { row in
                    Text((numbers[row.id] ?? 0).formatted()).monospacedDigit().foregroundStyle(.secondary)
                }
                .width(min: 50, ideal: 70)
                TableColumn("a", value: \BrickRow.a) { row in
                    Text(row.a.formatted()).monospacedDigit()
                }
                TableColumn("b", value: \BrickRow.b) { row in
                    Text(row.b.formatted()).monospacedDigit()
                }
                TableColumn("c", value: \BrickRow.c) { row in
                    Text(row.c.formatted()).monospacedDigit()
                }
            }
            .frame(minHeight: minimumTableHeight)
            .overlay {
                if rows.isEmpty && !isScanning {
                    Text("Keine Ergebnisse")
                        .foregroundStyle(.secondary)
                        .allowsHitTesting(false)
                }
            }
            if page.pageCount > 1 {
                HStack {
                    Button("Erste") { pageIndex = 0 }
                        .disabled(page.index == 0)
                    Button("Zurück") { pageIndex = page.index - 1 }
                        .disabled(page.index == 0)
                    Text("Seite \(page.index + 1, format: .number) von \(page.pageCount, format: .number)")
                        .monospacedDigit()
                    Button("Weiter") { pageIndex = page.index + 1 }
                        .disabled(page.index + 1 >= page.pageCount)
                    Button("Letzte") { pageIndex = page.pageCount - 1 }
                        .disabled(page.index + 1 >= page.pageCount)
                }
            }
        }
        .onChange(of: pageIndex) { _, _ in selectedBrick = nil }
        .onChange(of: sortOrder) { _, _ in pageIndex = 0 }
        .onChange(of: isScanning) { _, scanning in
            if scanning { pageIndex = 0 }
        }
    }
}

#Preview("Ziegeltabelle") {
    @Previewable @State var selected: Brick?
    @Previewable @State var sortOrder = [KeyPathComparator(\BrickRow.a)]
    let rows = [Brick(a: 240, b: 117, c: 44), Brick(a: 275, b: 252, c: 240),
                Brick(a: 693, b: 480, c: 140)].compactMap { $0 }.map(BrickRow.init(brick:))
    BrickResultsTable(rows: rows, selectedBrick: $selected, sortOrder: $sortOrder)
        .frame(width: 700, height: 300)
}
