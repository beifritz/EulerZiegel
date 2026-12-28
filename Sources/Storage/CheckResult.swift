import EulerZiegelCore

/// Ergebnis der Prüfung eines abgelegten Bereichs durch ein anderes Verfahren.
///
/// Verglichen werden primitive Ziegel: `missing` fand der Prüfer, der Bestand nicht;
/// `extra` steht im Bestand, der Prüfer fand ihn nicht.
struct CheckResult: Sendable, Equatable {
    /// Geprüfter Bereich größter Kanten; entspricht einem abgelegten Bereich.
    let edges: ClosedRange<Edge>
    /// Anzahl primitiver Ziegel im Bestand.
    let stored: Int
    /// Vom Prüfer gefunden, im Bestand fehlend; aufsteigend.
    let missing: [Brick]
    /// Im Bestand, vom Prüfer nicht gefunden; aufsteigend.
    let extra: [Brick]

    /// Ob Bestand und Prüfer übereinstimmen.
    var isMatch: Bool { missing.isEmpty && extra.isEmpty }

    /// Vergleicht Bestand und Prüfergebnis eines Bereichs.
    /// - Parameters:
    ///   - edges: Geprüfter Bereich.
    ///   - stored: Primitive Ziegel im Bestand.
    ///   - found: Primitive Ziegel des Prüfers.
    init(edges: ClosedRange<Edge>, stored: [Brick], found: [Brick]) {
        let storedSet = Set(stored)
        let foundSet = Set(found)
        self.edges = edges
        self.stored = storedSet.count
        self.missing = foundSet.subtracting(storedSet).sorted()
        self.extra = storedSet.subtracting(foundSet).sorted()
    }
}
