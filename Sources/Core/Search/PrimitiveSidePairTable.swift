/// Seitenpaartabelle nur für primitive Ziegel (`bricks=primitive`).
///
/// In einem primitiven Ziegel ist genau eine Kante ungerade, beide geraden sind durch 4
/// teilbar. Die Paarquelle trägt deshalb keine Kathete `≡ 2 (mod 4)` ein. Jede Zeile führt
/// ungerade und gerade Partner getrennt; ein neuer Partner wird nur gegen die Unterzeile
/// geprüft, mit der genau eine ungerade Kante entsteht. Treffer mit gemeinsamem ungeradem
/// Faktor werden verworfen.
struct PrimitiveSidePairTable {
    /// Untergrenze des Bereichs für die Array-Indizierung.
    let firstEdge: Edge
    /// Ungerade bzw. gerade Partner je größter Kante, Index `a − firstEdge`.
    var odd: [[Side]]
    var even: [[Side]]
    /// Gefundene primitive Ziegel ohne festgelegte Reihenfolge.
    var bricks: [Brick] = []
    /// Anzahl eingetragener Seitenpaare.
    var count = 0

    /// Legt eine leere Tabelle für einen Bereich größter Kanten an.
    /// - Parameter range: Bereich der größten Kante.
    init(range: ClosedRange<Edge>) {
        firstEdge = range.lowerBound
        odd = [[Side]](repeating: [], count: range.count)
        even = [[Side]](repeating: [], count: range.count)
    }

    /// Ergänzt ein Seitenpaar und prüft es gegen die passende Unterzeile.
    /// - Parameter pair: Gültiges Seitenpaar ohne Kathete `≡ 2 (mod 4)`, größere Kathete im Bereich.
    @inline(__always)
    mutating func add(_ pair: LegPair) {
        let index = pair.high.value - firstEdge
        count += 1
        let lowIsOdd = pair.low.value & 1 == 1
        // Ungerades a oder ungerader neuer Partner: Gegenstück gerade; sonst ungerade.
        if pair.high.value & 1 == 1 || lowIsOdd {
            check(pair, against: even[index])
        } else {
            check(pair, against: odd[index])
        }
        if lowIsOdd { odd[index].append(pair.low) } else { even[index].append(pair.low) }
    }

    @inline(__always)
    private mutating func check(_ pair: LegPair, against partners: [Side]) {
        for partner in partners where pair.low.perfectFaceDiagonal(with: partner) != nil {
            let brick = Brick(uncheckedPair: pair, c: partner)
            if brick.isPrimitive { bricks.append(brick) }
        }
    }

    /// Anzahl der Paarprüfungen: bei ungeradem `a` je Paar gerader Partner, sonst ungerade × gerade.
    var pairCheckCount: Int {
        var total = 0
        for index in odd.indices {
            let evenCount = even[index].count
            total += (firstEdge + index) & 1 == 1 ? evenCount * (evenCount - 1) / 2 : odd[index].count * evenCount
        }
        return total
    }
}

/// Auswahl der gemeldeten Ziegel als Typ (Option `bricks`).
protocol BrickSelectionRule {
    /// Ob nur primitive Ziegel gesucht werden.
    static var primitiveOnly: Bool { get }
}

/// Alle Ziegel einschließlich Vielfacher (Standard, `bricks=all`).
enum AllBricks: BrickSelectionRule { static let primitiveOnly = false }
/// Nur primitive Ziegel (`bricks=primitive`); nutzt Paritätseigenschaften zum Überspringen.
enum PrimitiveBricks: BrickSelectionRule { static let primitiveOnly = true }

/// Optionsachse der Ziegelauswahl.
enum BrickSelection {
    static let axis = BrickSearchOptionAxis(key: "bricks", values: ["all", "primitive"], defaultValue: "all",
                                            summary: "Alle Ziegel oder nur primitive (überspringt a ≡ 2 mod 4, prüft je Kante nur ungerade × gerade)")
}
