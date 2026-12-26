import EulerZiegelCore
import Foundation

/// Textformat für Ziegellisten: eine Zeile je Ziegel mit drei Kanten, getrennt durch Leerzeichen,
/// Tabulator, Komma oder Semikolon, in beliebiger Reihenfolge. Leere Zeilen und Zeilen ab `#`
/// zählen nicht.
///
/// Dient dem externen Abgleich (`--external`) und der Testreferenz. Veröffentlichte Listen mit
/// je einer Kante pro Datei lassen sich z. B. mit `paste` zu diesem Format verbinden.
enum BrickList {
    /// Fehler beim Lesen einer Liste.
    struct ParseError: LocalizedError, Equatable {
        let line: Int
        let text: String

        var errorDescription: String? { String(localized: "Zeile \(line): „\(text)“ ist kein Euler-Ziegel") }
    }

    /// Liest eine Liste.
    /// - Parameter text: Inhalt der Datei.
    /// - Returns: Primitive Ziegel ohne Wiederholung, aufsteigend, und die Zahl übersprungener
    ///   nicht primitiver Ziegel (Vielfache).
    /// - Throws: `ParseError` für Zeilen ohne drei Kanten eines Euler-Ziegels.
    static func parse(_ text: String) throws -> (bricks: [Brick], nonPrimitive: Int) {
        var bricks = Set<Brick>()
        var nonPrimitive = 0
        for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            let content = line.prefix { $0 != "#" }.trimmingCharacters(in: .whitespaces)
            guard !content.isEmpty else { continue }
            let edges = content.split { " \t,;".contains($0) }.compactMap { Int($0) }.sorted(by: >)
            guard edges.count == 3, let brick = Brick(a: edges[0], b: edges[1], c: edges[2]) else {
                throw ParseError(line: index + 1, text: String(line))
            }
            if brick.isPrimitive { bricks.insert(brick) } else { nonPrimitive += 1 }
        }
        return (bricks.sorted(), nonPrimitive)
    }

    /// Kopfangaben einer Liste aus Kommentarzeilen der Form `# Schlüssel: Wert`.
    /// - Parameter text: Inhalt der Datei.
    /// - Returns: Wert je Schlüssel; bei Wiederholung gilt der letzte.
    static func header(_ text: String) -> [String: String] {
        var values: [String: String] = [:]
        for line in text.split(separator: "\n") where line.hasPrefix("#") {
            let parts = line.dropFirst().split(separator: ":", maxSplits: 1)
            guard parts.count == 2 else { continue }
            values[parts[0].trimmingCharacters(in: .whitespaces)] = parts[1].trimmingCharacters(in: .whitespaces)
        }
        return values
    }

    /// Testreferenz im Listenformat mit Kopf: Bereich, Reihe, Stufe, Prüfsumme (Anzahl und Hash
    /// hexadezimal) und Herkunft.
    /// - Parameters:
    ///   - reference: Ausschnitt aus `SQLiteStore.testReference`.
    ///   - origin: Herkunft, z. B. Datum und Programmversion.
    /// - Returns: Dateiinhalt.
    static func format(_ reference: SQLiteStore.TestReference, origin: String) -> String {
        format(reference.bricks, header: [
            "EulerZiegel-Testreferenz",
            "Bereich: \(reference.edges.lowerBound)-\(reference.edges.upperBound)",
            "Reihe: \(reference.series)",
            "Stufe: \(reference.state)",
            "Prüfsumme: \(reference.checksum.count) \(String(reference.checksum.hash, radix: 16))",
            "Erzeugt: \(origin)",
        ])
    }

    /// Schreibt Ziegel im Listenformat, eine Zeile `a b c` je Ziegel.
    /// - Parameters:
    ///   - bricks: Ziegel.
    ///   - header: Kommentarzeilen ohne `#`, z. B. Herkunft und Bereich.
    /// - Returns: Text mit abschließendem Zeilenumbruch.
    static func format(_ bricks: [Brick], header: [String] = []) -> String {
        (header.map { "# \($0)" } + bricks.map { "\($0.a) \($0.b) \($0.c)" }).joined(separator: "\n") + "\n"
    }
}
