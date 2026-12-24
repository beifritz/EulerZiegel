import Foundation

/// Gemeinsamer lokalisierter Formatstil für Laufzeiten in GUI und CLI.
enum RunDurationFormat {
    /// Zeigt Dauern mit drei Nachkommastellen in passenden Zeiteinheiten.
    static let style = Duration.UnitsFormatStyle.units(
        allowed: [.hours, .minutes, .seconds],
        width: .narrow,
        fractionalPart: .show(length: 3)
    )

    /// Geschätzte Restdauer, grob gerundet: bis zwei Tage in Stunden, Minuten und Sekunden
    /// (höchstens zwei Einheiten), bis ein Jahr in Tagen und Stunden, darüber in Jahren,
    /// z. B. `12 Jahre` statt `105.361h 28m 53,647s`.
    /// - Parameters:
    ///   - seconds: Geschätzte Restdauer.
    ///   - locale: Regionale Darstellung.
    /// - Returns: Lokalisierter Text.
    static func estimate(seconds: Double, locale: Locale = .autoupdatingCurrent) -> String {
        let day = 86_400.0
        let year = 365.25 * day
        if seconds >= year {
            let years = (seconds / year).formatted(.number.precision(.significantDigits(2)).locale(locale))
            return String(localized: "\(years) Jahre", locale: locale)
        }
        let units: Set<Duration.UnitsFormatStyle.Unit> = seconds >= 2 * day ? [.days, .hours] : [.hours, .minutes, .seconds]
        return Duration.seconds(seconds.rounded())
            .formatted(.units(allowed: units, width: .narrow, maximumUnitCount: 2).locale(locale))
    }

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
