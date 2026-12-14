import Foundation

/// Gemeinsamer lokalisierter Formatstil für Laufzeiten in GUI und CLI.
enum RunDurationFormat {
    /// Zeigt Dauern mit drei Nachkommastellen in passenden Zeiteinheiten.
    static let style = Duration.UnitsFormatStyle.units(
        allowed: [.hours, .minutes, .seconds],
        width: .narrow,
        fractionalPart: .show(length: 3)
    )

    /// Dauer mit ihrem Anteil an der Gesamtdauer, z. B. `1,250s (42 %)`.
    /// - Parameters:
    ///   - duration: Dauer eines Abschnitts.
    ///   - total: Gesamtdauer; bei null ist der Anteil 0.
    /// - Returns: Lokalisierter Text.
    static func share(_ duration: Duration, of total: Duration) -> String {
        let fraction = total > .zero ? duration / total : 0
        return "\(duration.formatted(style)) (\(fraction.formatted(.percent.precision(.fractionLength(0)))))"
    }
}
