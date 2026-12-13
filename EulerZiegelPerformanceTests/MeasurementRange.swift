/// Bewährte Messbereiche `1…upper` mit erwarteter Ziegelzahl.
///
/// Jeder Test wählt seine Zeile über einen Verweis (z. B. `.upTo600k`); Grenze und
/// erwartete Zahl passen so immer zusammen. Ermittelt am 2026-12-13 mit der
/// Release-CLI (`euclid/side-pairs`), bis 1 Mio. gegengeprüft mit `gaussian/direct`;
/// bis 10 Mio. Hash `d46e8fa4157ca9ec` der sortierten Ziegelliste.
enum MeasurementRange: CaseIterable {
    case upTo1k, upTo10k, upTo20k, upTo30k, upTo50k, upTo100k, upTo200k, upTo300k, upTo600k
    case upTo1M, upTo2M, upTo5M, upTo10M

    /// Größte Kante des Bereichs.
    var upper: Int {
        switch self {
        case .upTo1k: 1_000
        case .upTo10k: 10_000
        case .upTo20k: 20_000
        case .upTo30k: 30_000
        case .upTo50k: 50_000
        case .upTo100k: 100_000
        case .upTo200k: 200_000
        case .upTo300k: 300_000
        case .upTo600k: 600_000
        case .upTo1M: 1_000_000
        case .upTo2M: 2_000_000
        case .upTo5M: 5_000_000
        case .upTo10M: 10_000_000
        }
    }

    /// Anzahl aller Ziegel mit größter Kante bis `upper`.
    var bricks: Int {
        switch self {
        case .upTo1k: 10
        case .upTo10k: 151
        case .upTo20k: 320
        case .upTo30k: 492
        case .upTo50k: 839
        case .upTo100k: 1_714
        case .upTo200k: 3_487
        case .upTo300k: 5_268
        case .upTo600k: 10_655
        case .upTo1M: 17_873
        case .upTo2M: 35_937
        case .upTo5M: 90_267
        case .upTo10M: 180_953
        }
    }
}
