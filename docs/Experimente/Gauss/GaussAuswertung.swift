// Erste Auswertung der Flächenerzeuger primitiver Euler-Ziegel (Beobachtung, kein Beweis).
// Vergleich mit allen primitiven Kathetenpaaren desselben Bereichs als Grundlinie.
// Kein Bestandteil eines Xcode-Targets.
//
// Bau und Lauf aus dem Repository-Wurzelverzeichnis:
//   mkdir -p /tmp/gauss-auswertung
//   cp docs/Experimente/Gauss/GaussAuswertung.swift /tmp/gauss-auswertung/main.swift
//   grep -v '@testable import' Tests/UnitTests/GaussianAnalysis.swift > /tmp/gauss-auswertung/analyse.swift
//   swiftc -O -module-name EulerZiegelCore $(find Sources/Core -name '*.swift') \
//       /tmp/gauss-auswertung/analyse.swift /tmp/gauss-auswertung/main.swift -o /tmp/gauss-auswertung/auswertung
//   /tmp/gauss-auswertung/auswertung [obergrenze]

import Foundation

let upper = CommandLine.arguments.count > 1 ? Int(CommandLine.arguments[1]) ?? 100_000 : 100_000

/// Setzt `u · Π π^e` wieder zusammen.
func product(_ unit: GaussInt, _ factors: [GaussianPrimePower]) -> GaussInt {
    factors.reduce(unit) { value, power in (0..<power.exponent).reduce(value) { partial, _ in partial * power.prime } }
}

/// Kennzahlen über eine Menge von Erzeugern.
struct Statistics {
    var faces = 0
    var gaussianPrimes = 0
    var distinctPrimes: [Int: Int] = [:]
    var norms: [Int: Int] = [:]
    var generators: [GaussInt: Int] = [:]
    var generatorNorms: [Double] = []

    mutating func add(_ generator: GaussInt, _ factors: [GaussianPrimePower]) {
        faces += 1
        generators[generator, default: 0] += 1
        generatorNorms.append(Double(generator.norm))
        if factors.count == 1 && factors[0].exponent == 1 { gaussianPrimes += 1 }
        distinctPrimes[factors.count, default: 0] += 1
        for power in factors { norms[Int(power.prime.norm), default: 0] += 1 }
    }

    func report(_ title: String) {
        print("\(title): \(faces) Erzeuger")
        print(String(format: "  Erzeuger ist Gaußsche Primzahl: %d (%.1f %%)", gaussianPrimes, 100 * Double(gaussianPrimes) / Double(max(faces, 1))))
        let omega = distinctPrimes.keys.sorted().map { key in
            String(format: "%d: %.1f %%", key, 100 * Double(distinctPrimes[key]!) / Double(faces))
        }
        print("  Verschiedene Primfaktoren je Erzeuger: " + omega.joined(separator: ", "))
        let top = norms.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.prefix(10)
        let share = top.map { String(format: "%d (%.1f %%)", $0.key, 100 * Double($0.value) / Double(faces)) }
        print("  Häufigste Primnormen (Anteil der Erzeuger): " + share.joined(separator: ", "))
        let sortedNorms = generatorNorms.sorted()
        print(String(format: "  Verschiedene Erzeuger: %d; Median der Norm N(w): %.0f", generators.count, sortedNorms[sortedNorms.count / 2]))
        let frequent = generators.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key.norm < $1.key.norm }.prefix(10)
        print("  Häufigste Erzeuger: " + frequent.map { "\($0.key.re)+\($0.key.im)i×\($0.value)" }.joined(separator: ", "))
    }
}

// Primitive Ziegel über die Gauß-Suche.
let configuration = try BrickSearchConfiguration(from: 1, to: upper)
let bricks = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...upper,
                                                        hooks: NoHooks()).bricks.filter(\.isPrimitive).sorted()
var brickStatistics = Statistics()
var scales: [Int: Int] = [:]
var sharedNorms = 0
print("Primitive Ziegel bis \(upper): \(bricks.count)")
for (index, brick) in bricks.enumerated() {
    let faces = brick.gaussianFaceGenerators
    precondition(faces.count == 3)
    var normSets: [Set<Int>] = []
    for face in faces {
        precondition(face.generator.legPair(scale: face.scale) == face.legs)
        precondition(product(face.unit, face.primeFactors) == face.generator)
        brickStatistics.add(face.generator, face.primeFactors)
        scales[face.scale, default: 0] += 1
        normSets.append(Set(face.primeFactors.map { Int($0.prime.norm) }))
    }
    if !normSets[0].isDisjoint(with: normSets[1]) || !normSets[0].isDisjoint(with: normSets[2]) || !normSets[1].isDisjoint(with: normSets[2]) {
        sharedNorms += 1
    }
    if index < 8 {
        let text = faces.map { face in
            let factors = face.primeFactors.map { "(\($0.prime.re)+\($0.prime.im)i)^\($0.exponent)" }.joined(separator: "·")
            return "(\(face.legs.high.value),\(face.legs.low.value)): k=\(face.scale), w=\(face.generator.re)+\(face.generator.im)i = [\(face.unit.re)+\(face.unit.im)i]·\(factors)"
        }
        print("  \(brick)")
        for line in text { print("    \(line)") }
    }
}

// Grundlinie: alle primitiven Kathetenpaare mit größerer Kathete bis zur Grenze.
var baseline = Statistics()
for pair in try EuclidSidePairSearch.primitivePairs(maxEdge: upper, source: EuclidAllN.self) {
    guard let face = GaussianFaceGenerator(legs: pair) else { preconditionFailure() }
    precondition(face.scale == 1)
    baseline.add(face.generator, face.primeFactors)
}

print("")
brickStatistics.report("Flächen primitiver Ziegel")
let topScales = scales.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.prefix(12)
print("  Häufigste Skalierungen k: " + topScales.map { "\($0.key)×\($0.value)" }.joined(separator: ", "))
print(String(format: "  Ziegel, bei denen zwei Flächen eine Primnorm teilen: %d von %d (%.1f %%)", sharedNorms, bricks.count, 100 * Double(sharedNorms) / Double(max(bricks.count, 1))))
print("")
baseline.report("Grundlinie: alle primitiven Kathetenpaare")
