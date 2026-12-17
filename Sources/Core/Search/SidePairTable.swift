/// Legt fest, wie Speicher für eine Partnerzeile reserviert wird.
protocol SidePairReservation {
    /// Darf die Kapazität ändern, muss Inhalt und Reihenfolge erhalten.
    /// - Parameter row: Gerade oder ungerade Partnerzeile vor dem nächsten Eintrag.
    func reserve(_ row: inout [Side])
}

/// Seitenpaartabelle eines Suchbereichs mit den daraus gefundenen primitiven Ziegeln.
///
/// Gemeinsames Gerüst aller SidePairs-Suchwege: Die Paarquelle trägt jedes Seitenpaar
/// genau einmal ein, `add` prüft es sofort gegen die bisherigen Partner derselben größten
/// Kante. In einem primitiven Ziegel ist genau eine Kante ungerade, beide geraden sind
/// durch 4 teilbar. Die Paarquelle trägt deshalb keine Kathete `≡ 2 (mod 4)` ein. Jede
/// Zeile führt ungerade und gerade Partner getrennt; ein neuer Partner wird nur gegen die
/// Unterzeile geprüft, mit der genau eine ungerade Kante entsteht. Treffer mit gemeinsamem
/// ungeradem Faktor werden verworfen.
struct SidePairTable {
    /// Untergrenze des Bereichs für die Array-Indizierung.
    let firstEdge: Edge
    /// Ungerade bzw. gerade Partner je größter Kante, Index `a − firstEdge`.
    var odd: [[Side]]
    var even: [[Side]]
    /// Gefundene primitive Ziegel ohne festgelegte Reihenfolge.
    var bricks: [Brick] = []
    /// Anzahl eingetragener Seitenpaare.
    var count = 0
    /// Verworfene Treffer mit ggT > 1 (Filterstatistik).
    var nonPrimitiveHits = 0

    /// Legt eine leere Tabelle für einen Bereich größter Kanten an.
    /// - Parameter range: Bereich der größten Kante.
    init(range: ClosedRange<Edge>) {
        firstEdge = range.lowerBound
        odd = [[Side]](repeating: [], count: range.count)
        even = [[Side]](repeating: [], count: range.count)
    }

    /// Prüft ein Seitenpaar gegen die passende Unterzeile und trägt es ein.
    /// - Parameters:
    ///   - pair: Gültiges Seitenpaar ohne Kathete `≡ 2 (mod 4)`, größere Kathete im Bereich.
    ///   - reservation: Speicherreservierung vor dem Eintragen des Partners.
    @inline(__always)
    mutating func add(_ pair: LegPair, reservation: some SidePairReservation) {
        let index = pair.high.value - firstEdge
        count += 1
        let lowIsOdd = pair.low.value & 1 == 1
        // Ungerades a oder ungerader neuer Partner: Gegenstück gerade; sonst ungerade.
        if pair.high.value & 1 == 1 || lowIsOdd {
            check(pair, against: even[index])
        } else {
            check(pair, against: odd[index])
        }
        if lowIsOdd {
            reservation.reserve(&odd[index])
            odd[index].append(pair.low)
        } else {
            reservation.reserve(&even[index])
            even[index].append(pair.low)
        }
    }

    @inline(__always)
    private mutating func check(_ pair: LegPair, against partners: [Side]) {
        for partner in partners where pair.low.perfectFaceDiagonal(with: partner) != nil {
            let brick = Brick(uncheckedPair: pair, c: partner)
            if brick.isPrimitive { bricks.append(brick) } else { nonPrimitiveHits += 1 }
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

    /// Durch die Paritätsaufteilung gesparte Paarprüfungen: `n(n−1)/2` je Zeile mit `n`
    /// Partnern abzüglich `pairCheckCount`.
    var savedPairCheckCount: Int {
        var all = 0
        for index in odd.indices {
            let n = odd[index].count + even[index].count
            all += n * (n - 1) / 2
        }
        return all - pairCheckCount
    }

    /// Meldet Paarprüfungen, gesparte Prüfungen, Treffer und verworfene Treffer an die Statistik;
    /// ohne Statistik wirkungslos.
    /// - Parameter hooks: Add-ons des Bereichs.
    func countFilterSteps<H: SearchHooks>(_ hooks: H) {
        guard hooks.countsFilterSteps else { return }
        hooks.countFilter(.pairCheck, times: pairCheckCount)
        hooks.countFilter(.primitiveSavedPairCheck, times: savedPairCheckCount)
        hooks.countFilter(.pairHit, times: bricks.count)
        hooks.countFilter(.nonPrimitiveHit, times: nonPrimitiveHits)
    }
}
