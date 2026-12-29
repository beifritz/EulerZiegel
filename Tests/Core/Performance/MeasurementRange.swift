/// Bewährte Messbereiche `1…upper` mit erwarteter Ziegelzahl.
///
/// Jeder Test wählt seine Zeile über einen Verweis (z. B. `.upTo600k`); Grenze und
/// erwartete Zahl passen so immer zusammen. Die Zuordnung zielt auf etwa 0,2 s je
/// Iteration (Release, ein Worker); Zusatzzeilen bleiben für größere Messungen. Primitive
/// Ziegelzahlen ermittelt am 2026-12-15 mit der Release-CLI, `gaussian/direct` und
/// `euclid/side-pairs` übereinstimmend.
enum MeasurementRange: CaseIterable {
    case upTo1k, upTo10k, upTo15k, upTo20k, upTo30k, upTo100k, upTo150k, upTo200k, upTo300k, upTo400k, upTo500k, upTo600k
    case upTo1M, upTo5M, upTo10M

    /// Größte Kante des Bereichs.
    var upper: Int {
        switch self {
        case .upTo1k: 1_000
        case .upTo10k: 10_000
        case .upTo15k: 15_000
        case .upTo20k: 20_000
        case .upTo30k: 30_000
        case .upTo100k: 100_000
        case .upTo150k: 150_000
        case .upTo200k: 200_000
        case .upTo300k: 300_000
        case .upTo400k: 400_000
        case .upTo500k: 500_000
        case .upTo600k: 600_000
        case .upTo1M: 1_000_000
        case .upTo5M: 5_000_000
        case .upTo10M: 10_000_000
        }
    }

    /// Anzahl primitiver Ziegel mit größter Kante bis `upper`.
    var bricks: Int {
        switch self {
        case .upTo1k: 5
        case .upTo10k: 19
        case .upTo15k: 24
        case .upTo20k: 29
        case .upTo30k: 36
        case .upTo100k: 65
        case .upTo150k: 76
        case .upTo200k: 87
        case .upTo300k: 113
        case .upTo400k: 138
        case .upTo500k: 162
        case .upTo600k: 180
        case .upTo1M: 242
        case .upTo5M: 528
        case .upTo10M: 704
        }
    }
}
