// Einmalige Laufzeiteinordnung: Gauß-Seitenpaarsuche gegen Euklid/SidePairs.
// Ein Worker, ein Bereich 1...N, Tripelzählung aus; Median aus drei Messungen
// nach einem Aufwärmlauf. Kein Bestandteil eines Xcode-Targets.
//
// Bau und Lauf aus dem Repository-Wurzelverzeichnis:
//   mkdir -p /tmp/gauss-messung
//   cp docs/Experimente/Gauss/GaussMessung.swift /tmp/gauss-messung/main.swift
//   swiftc -O -module-name EulerZiegelCore $(find Sources/Core -name '*.swift') \
//       /tmp/gauss-messung/main.swift -o /tmp/gauss-messung/messung
//   /tmp/gauss-messung/messung

let clock = ContinuousClock()

/// Führt einen Lauf aus und liefert Dauer in ms und sortierte Ziegel.
func run(_ search: () throws -> [Brick]) throws -> (ms: Double, bricks: [Brick]) {
    var bricks: [Brick] = []
    let duration = try clock.measure { bricks = try search() }
    let ms = Double(duration.components.seconds) * 1_000 + Double(duration.components.attoseconds) / 1e15
    return (ms, bricks.sorted())
}

/// Aufwärmlauf und Messungen; bei Läufen über 60 s nur eine Messung.
func measure(_ name: String, _ search: () throws -> [Brick]) throws -> [Brick] {
    let warmup = try run(search)
    var times: [Double] = []
    let count = warmup.ms > 60_000 ? 1 : 3
    for _ in 0..<count {
        let result = try run(search)
        precondition(result.bricks == warmup.bricks)
        times.append(result.ms)
    }
    times.sort()
    let median = times[times.count / 2]
    let all = times.map { String(format: "%.1f", $0) }.joined(separator: ", ")
    print("  \(name): Median \(String(format: "%.1f", median)) ms (\(all)), Aufwärmen \(String(format: "%.1f", warmup.ms)) ms, Ziegel \(warmup.bricks.count)")
    return warmup.bricks
}

for upper in [100_000, 1_000_000] {
    let configuration = try BrickSearchConfiguration(from: 1, to: upper)
    print("1...\(upper)")
    let euclid = try measure("Euklid") {
        let primitives = try EuclidSidePairSearch.primitivePairs(maxEdge: upper, source: EuclidAllN.self)
        return try EuclidSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...upper,
                                                        primitives: primitives, hooks: NoHooks()).bricks
    }
    let gauss = try measure("Gauß  ") {
        try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...upper,
                                                  hooks: NoHooks()).bricks
    }
    print("  Ziegellisten gleich: \(euclid == gauss)")
}
