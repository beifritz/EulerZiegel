import EulerZiegelCore

/// Prüfsumme einer Ziegelmenge: Anzahl und ordnungsunabhängiger 64-Bit-Hash.
///
/// Der Hash ist die Summe eines Mischwerts je Ziegel modulo 2⁶⁴. Die Prüfsumme zweier
/// disjunkter Mengen ist daher die Summe ihrer Prüfsummen; `SQLiteStore` addiert sie beim
/// Vereinigen angrenzender Bereiche, ohne die Ziegel erneut zu lesen. Der Mischwert ist Teil
/// des Ablageformats (Spalten `brick_count`, `brick_hash` in `ranges`) und darf sich nicht ändern.
struct BrickChecksum: Hashable, Sendable {
    /// Zahl der Ziegel.
    var count = 0
    /// Summe der Mischwerte modulo 2⁶⁴.
    var hash: UInt64 = 0

    /// Prüfsumme einer Ziegelmenge.
    /// - Parameter bricks: Ziegel ohne Wiederholung.
    init<S: Sequence>(_ bricks: S) where S.Element == Brick {
        for brick in bricks { add(a: brick.a, b: brick.b, c: brick.c) }
    }

    /// Prüfsumme aus gespeicherten Werten.
    /// - Parameters:
    ///   - count: Zahl der Ziegel.
    ///   - hash: Hash als Bitmuster.
    init(count: Int = 0, hash: UInt64 = 0) {
        self.count = count
        self.hash = hash
    }

    /// Nimmt einen Ziegel auf.
    /// - Parameters:
    ///   - a: Größte Kante.
    ///   - b: Mittlere Kante.
    ///   - c: Kleinste Kante.
    mutating func add(a: Edge, b: Edge, c: Edge) {
        count += 1
        hash &+= Self.mix(a: a, b: b, c: c)
    }

    /// Prüfsumme der Vereinigung zweier disjunkter Mengen.
    static func + (lhs: Self, rhs: Self) -> Self {
        Self(count: lhs.count + rhs.count, hash: lhs.hash &+ rhs.hash)
    }

    /// Mischwert eines Ziegels: SplitMix64-Schritte über die drei Kanten.
    static func mix(a: Edge, b: Edge, c: Edge) -> UInt64 {
        var state = splitMix(UInt64(a))
        state = splitMix(state ^ UInt64(b))
        return splitMix(state ^ UInt64(c))
    }

    /// Ein SplitMix64-Schritt (Steele, Lea und Flood 2014).
    private static func splitMix(_ value: UInt64) -> UInt64 {
        var z = value &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
