import Foundation

/// Gemeinsamer lokalisierter Formatstil für Laufzeiten in GUI und CLI.
enum RunDurationFormat {
    /// Zeigt Dauern mit drei Nachkommastellen in passenden Zeiteinheiten.
    static let style = Duration.UnitsFormatStyle.units(
        allowed: [.hours, .minutes, .seconds],
        width: .narrow,
        fractionalPart: .show(length: 3)
    )
}
