// ProtocolLesson.swift
// Lernbeispiel [VI]: Protokolle für Add-ons, Filter und Suchwege, vereinfacht nach EulerZiegel.
// Nicht Teil eines Targets; eigenständig ausführen:
//   swiftc -O -parse-as-library docs/Experimente/ProtocolLesson/ProtocolLesson.swift -o /tmp/lesson && /tmp/lesson
// Gemessen 2026-12-12 (n = 6.000): generisch ~0,026 s, existenziell (`any`, Filter zur Laufzeit gewählt) ~0,047 s.


// MARK: 1. Ein Protokoll als "Vertrag": Pflicht-Eigenschaften und Pflicht-Funktionen

/// Jedes Add-on MUSS einen Schlüssel und eine Beschriftung liefern (Pflicht-Eigenschaften)
/// und KANN auf Einhängepunkte reagieren (Funktionen mit Standardverhalten).
protocol SearchAddOn {
    /// Pflicht: nur lesbar (`get`), statisch = gehört zum Typ, nicht zur Instanz.
    static var key: String { get }
    /// Pflicht: Beschriftung für CLI/GUI.
    static var label: String { get }
    /// Pflicht: ob das Add-on für alle Suchwege gilt.
    static var isGeneral: Bool { get }

    /// Einhängepunkt je Schleifenschritt.
    mutating func step(_ offset: Int, of total: Int) throws
    /// Einhängepunkt am Bereichsende; liefert optional einen Zählwert.
    mutating func finish(count: Int) -> Int?
}

/// Protokoll-Erweiterung: Standardverhalten. Wer nichts braucht, implementiert nichts.
extension SearchAddOn {
    static var isGeneral: Bool { true }
    mutating func step(_ offset: Int, of total: Int) throws {}
    mutating func finish(count: Int) -> Int? { nil }
}

// MARK: 2. Konforme Typen: struct und enum

/// Abbruch: braucht nur `step`. Alles andere kommt aus der Erweiterung.
struct Cancellation: SearchAddOn {
    static let key = "cancellation"           // erfüllt `static var key { get }`
    static let label = "Abbruch prüfen"
    var checks = 0

    mutating func step(_ offset: Int, of total: Int) throws {
        if offset & 255 == 0 { checks += 1 }      // echt: try Task.checkCancellation()
    }
}

/// Tripelzahl: wegabhängig, nutzt `finish`.
struct TripletCount: SearchAddOn {
    static let key = "tripletCount"
    static let label = "Tripelzahl erfassen"
    static var isGeneral: Bool { false }      // überschreibt den Standard
    mutating func finish(count: Int) -> Int? { count }
}

/// Auch ein enum kann ein Protokoll erfüllen – praktisch für feste Varianten.
enum FilterKind: String, CaseIterable, CustomStringConvertible {
    case parity, residues
    var description: String { self == .parity ? "Parität" : "Residuen" }   // Pflicht aus CustomStringConvertible
}

// MARK: 3. associatedtype: der Vertrag lässt einen Typ offen

/// Ein Filter mit eigenem "Zustand"-Typ; jeder Filter legt ihn selbst fest.
protocol SearchFilter {
    associatedtype Statistics                 // Platzhalter, wird je Filter konkret
    func allows(_ a: Int, _ b: Int) -> Bool
    var statistics: Statistics { get }
}

struct ParityFilter: SearchFilter {
    typealias Statistics = Int               // hier: Anzahl verworfener Paare (vereinfacht)
    let statistics = 0
    func allows(_ a: Int, _ b: Int) -> Bool { !(a & 1 == 1 && b & 1 == 1) }
}

struct NoFilter: SearchFilter {
    let statistics: Void = ()
    func allows(_ a: Int, _ b: Int) -> Bool { true }
}

// MARK: 4. Zusammensetzen: zwei Add-ons ergeben wieder ein Add-on

struct Both<A: SearchAddOn, B: SearchAddOn>: SearchAddOn {
    static var key: String { A.key + "+" + B.key }
    static var label: String { A.label + ", " + B.label }
    var first: A
    var second: B
    mutating func step(_ offset: Int, of total: Int) throws {
        try first.step(offset, of: total)
        try second.step(offset, of: total)
    }
    mutating func finish(count: Int) -> Int? { second.finish(count: count) ?? first.finish(count: count) }
}

// MARK: 5. Ein Suchweg nutzt Protokolle: generisch (statisch) oder existenziell (dynamisch)

/// Generisch: Der Compiler erzeugt je Kombination aus A und F eine eigene, schnelle Variante.
func bruteForcePairs<A: SearchAddOn, F: SearchFilter>(upTo n: Int, addOn: inout A, filter: F) throws -> (pairs: Int, count: Int?) {
    var pairs = 0
    for a in 2...n {
        try addOn.step(a, of: n)
        for b in 1..<a where filter.allows(a, b) {
            let s = a * a + b * b
            let r = Int(Double(s).squareRoot())
            if r * r == s { pairs += 1 }
        }
    }
    return (pairs, addOn.finish(count: pairs))
}

/// Existenziell (`any`): ein Typ für alle; Aufrufe gehen zur Laufzeit über eine Tabelle.
func bruteForcePairsDynamic(upTo n: Int, filter: any SearchFilter) -> Int {
    var pairs = 0
    for a in 2...n {
        for b in 1..<a where filter.allows(a, b) {
            let s = a * a + b * b
            let r = Int(Double(s).squareRoot())
            if r * r == s { pairs += 1 }
        }
    }
    return pairs
}

// MARK: 6. Beschreibende Daten aus den Typen ableiten (z. B. für --help oder GUI)

let addOnTypes: [any SearchAddOn.Type] = [Cancellation.self, TripletCount.self]

@main
struct Lesson {
    static func main() throws {
        print("Add-ons aus Typen abgeleitet:")
        for type in addOnTypes {
            print("  --\(type.key)  \(type.label)  \(type.isGeneral ? "allgemein" : "wegabhängig")")
        }
        print("Filter (enum): " + FilterKind.allCases.map(\.description).joined(separator: ", "))

        var combined = Both(first: Cancellation(), second: TripletCount())
        print("Kombiniert: \(type(of: combined).key)")

        let n = 6_000
        let clock = ContinuousClock()
        var result = (pairs: 0, count: Int?.none)
        let generic = try clock.measure { result = try bruteForcePairs(upTo: n, addOn: &combined, filter: ParityFilter()) }
        print("Generisch:    \(result.pairs) Paare, Zählwert \(result.count ?? -1), Abbruchprüfungen \(combined.first.checks), \(generic)")
        // Wie bei einem Profil: Der Filter steht erst zur Laufzeit fest.
        let chosen: any SearchFilter = CommandLine.arguments.count > 5 ? NoFilter() : ParityFilter()
        var dynamicPairs = 0
        let dynamic = clock.measure { dynamicPairs = bruteForcePairsDynamic(upTo: n, filter: chosen) }
        print("Existenziell: \(dynamicPairs) Paare, \(dynamic)")
    }
}
