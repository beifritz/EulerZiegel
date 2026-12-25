import Foundation
import EulerZiegelCore

/// Sammlung der Funde eines Scans für „Dimensionen“: Anzahl, Volumensumme, letzter und größter Ziegel.
///
/// Rechnet in Kanteneinheiten; der Maßstab wirkt erst in der Anzeige. Das Volumen ist ein
/// `Double`, weil das Kantenprodukt `Int` überschreiten kann; für die Anzeige genügt die Näherung.
struct DimensionSummary: Equatable {
    private(set) var count = 0
    private(set) var totalVolume = 0.0
    /// Zuletzt empfangener Ziegel; bei parallelen Paketen gilt die Empfangsreihenfolge.
    private(set) var latest: Brick?
    /// Ziegel mit dem größten Volumen.
    private(set) var largest: Brick?

    /// Übernimmt die Ziegel eines Pakets einmal; bereits gezählte Ziegel nicht erneut übergeben.
    mutating func add(_ bricks: [Brick]) {
        for brick in bricks {
            let volume = Self.volume(of: brick)
            count += 1
            totalVolume += volume
            if largest.map({ volume > Self.volume(of: $0) }) ?? true { largest = brick }
        }
        if let last = bricks.last { latest = last }
    }

    /// Kante des Würfels mit demselben Gesamtvolumen.
    var cubeEdge: Double { cbrt(totalVolume) }

    /// Volumen in Kanteneinheiten hoch drei.
    static func volume(of brick: Brick) -> Double { Double(brick.a) * Double(brick.b) * Double(brick.c) }
}

/// Darstellung von Längen und Volumina bei einem festen Maßstab von 1 mm je Kanteneinheit.
enum DimensionFormat {
    /// Länge einer Kanteneinheit in Metern.
    static let metersPerUnit = 0.001

    /// Formatiert eine Länge in Kanteneinheiten mit passender Einheit (mm, cm, m, km).
    static func length(_ units: Double) -> String {
        let meters = units * metersPerUnit
        let unit: UnitLength = switch meters {
        case ..<0.01: .millimeters
        case ..<1: .centimeters
        case ..<1_000: .meters
        default: .kilometers
        }
        return Measurement(value: meters, unit: UnitLength.meters).converted(to: unit).formatted(style())
    }

    /// Formatiert ein Volumen in Kanteneinheiten hoch drei mit passender Einheit (cm³, l, m³, km³).
    static func volume(_ cubicUnits: Double) -> String {
        let cubicMeters = cubicUnits * pow(metersPerUnit, 3)
        let unit: UnitVolume = switch cubicMeters {
        case ..<0.001: .cubicCentimeters
        case ..<1: .liters
        case ..<1e9: .cubicMeters
        default: .cubicKilometers
        }
        return Measurement(value: cubicMeters, unit: UnitVolume.cubicMeters).converted(to: unit).formatted(style())
    }

    private static func style<U: Dimension>() -> Measurement<U>.FormatStyle {
        .measurement(width: .abbreviated, usage: .asProvided,
                     numberFormatStyle: .number.precision(.significantDigits(1...4)))
    }
}

/// Vertraute Vergleichsobjekte, nach Volumen aufsteigend.
///
/// Bezugsvolumen und Herkunft:
/// - Zuckerwürfel: angenommener Würfel mit 1,5 cm Kante (3,375 cm³), Schätzung.
/// - Literkarton: Nennvolumen 1 l.
/// - Badewanne: übliche Füllmenge 150 l, Schätzung.
/// - Schwimmbecken: olympisches Becken mit Mindestmaßen 50 × 25 × 2 m (World Aquatics).
/// - Cheops-Pyramide: ursprüngliches Volumen etwa 2,6 Mio. m³, Schätzung.
/// - Kubikkilometer: definierter Vergleichswürfel mit 1 km Kante.
/// - Mond und Erde: 2,1968 · 10¹⁹ m³ bzw. 1,08321 · 10²¹ m³ (NASA Planetary Fact Sheet).
enum VolumeReference: CaseIterable {
    case sugarCube, literCarton, bathtub, swimmingPool, pyramid, cubicKilometer, moon, earth

    /// Bezugsvolumen in Kubikmetern.
    var cubicMeters: Double {
        switch self {
        case .sugarCube: 3.375e-6
        case .literCarton: 1e-3
        case .bathtub: 0.15
        case .swimmingPool: 2_500
        case .pyramid: 2.6e6
        case .cubicKilometer: 1e9
        case .moon: 2.1968e19
        case .earth: 1.08321e21
        }
    }

    var title: String {
        switch self {
        case .sugarCube: String(localized: "Zuckerwürfel")
        case .literCarton: String(localized: "Literkarton")
        case .bathtub: String(localized: "Badewannenfüllung")
        case .swimmingPool: String(localized: "olympisches Schwimmbecken")
        case .pyramid: String(localized: "Cheops-Pyramide")
        case .cubicKilometer: String(localized: "Kubikkilometer")
        case .moon: String(localized: "Mond")
        case .earth: String(localized: "Erde")
        }
    }

    /// Kurze Aussage wie „entspricht etwa 8,2 × Badewannenfüllung“; misst am größten
    /// Objekt, das höchstens so groß ist, sonst am kleinsten.
    /// - Parameter cubicUnits: Volumen in Kanteneinheiten hoch drei.
    static func comparison(_ cubicUnits: Double) -> String {
        let cubicMeters = cubicUnits * pow(DimensionFormat.metersPerUnit, 3)
        let reference = allCases.last { $0.cubicMeters <= cubicMeters } ?? .sugarCube
        let factor = (cubicMeters / reference.cubicMeters).formatted(.number.precision(.significantDigits(1...2)))
        return String(localized: "entspricht etwa \(factor) × \(reference.title)")
    }
}
