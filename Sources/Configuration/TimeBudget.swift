import EulerZiegelCore
import Foundation

/// Zeitbudget eines Suchlaufs: höchste aktive Laufzeit in Sekunden (`run.timeLimit`, `--time-limit`).
///
/// Nach Ablauf endet der Lauf wie mit Stop: Gesichertes bleibt, der Lauf gilt als abgebrochen
/// und lässt sich fortsetzen. Bestätigte Pausen zählen nicht.
enum TimeBudget {
    /// Textform wie `90m`, `8h`, `1h30m` oder `45s`; eine Zahl ohne Einheit sind Sekunden.
    struct Format: ParseableFormatStyle {
        var parseStrategy: Strategy { Strategy() }

        /// Kürzeste Form aus Stunden, Minuten und Sekunden, z. B. `1h30m`.
        func format(_ seconds: Int) -> String {
            let parts = [(seconds / 3_600, "h"), (seconds / 60 % 60, "m"), (seconds % 60, "s")]
                .filter { $0.0 > 0 }.map { "\($0.0)\($0.1)" }
            return parts.isEmpty ? "0s" : parts.joined()
        }

        /// Liest die Textform; Einheiten `h`, `m`, `s` dürfen kombiniert werden.
        struct Strategy: ParseStrategy {
            func parse(_ value: String) throws -> Int {
                let text = value.filter { !$0.isWhitespace }.lowercased()
                if let seconds = Int(text), seconds > 0 { return seconds }
                var seconds = 0
                var digits = ""
                var units: Set<Character> = []
                for character in text {
                    if character.isASCII, character.isNumber {
                        digits.append(character)
                        continue
                    }
                    guard let factor = ["h": 3_600, "m": 60, "s": 1][character], let number = Int(digits),
                          units.insert(character).inserted else { throw invalid(value) }
                    seconds += number * factor
                    digits = ""
                }
                guard digits.isEmpty, seconds > 0 else { throw invalid(value) }
                return seconds
            }

            private func invalid(_ value: String) -> ProfileError {
                ProfileError(message: String(localized: "Ungültiges Zeitbudget '\(value)'; erwartet z. B. 90m, 8h, 1h30m oder Sekunden."))
            }
        }
    }

    /// Wartet, bis die aktive Laufzeit seit dem Aufruf das Budget erreicht.
    ///
    /// Bestätigte Pausen der Steuerung verlängern die Wartezeit; ohne Steuerung zählt die Uhrzeit.
    /// - Parameters:
    ///   - seconds: Zeitbudget.
    ///   - control: Pausensteuerung des Laufs.
    /// - Returns: true, wenn das Budget erreicht ist; false, wenn der wartende Task vorher abgebrochen wurde.
    static func wait(seconds: Int, control: EulerCore.RunControl?) async -> Bool {
        let limit = Duration.seconds(seconds)
        let start = ContinuousClock.now
        while true {
            let used = control?.elapsed(since: start) ?? start.duration(to: .now)
            guard used < limit else { return true }
            // Pausen verlängern die Restzeit; nach dem Aufwachen wird neu gemessen.
            do { try await Task.sleep(for: limit - used) } catch { return false }
        }
    }
}
