// CapabilityLesson.swift
// Lernbeispiel [VI]: Fähigkeiten eines Suchwegs als Protokolle statt als Tabelle.
// Nicht Teil eines Targets; eigenständig ausführen:
//   swiftc -parse-as-library docs/Experimente/ProtocolLesson/CapabilityLesson.swift -o /tmp/capabilities && /tmp/capabilities
// Kernaussage: Eine Eigenheit wie "gaussian/direct hat keine Seitenpaartabelle, also ist
// sidePairCapacity wirkungslos" folgt aus der fehlenden Konformität zu `UsesSidePairTable`;
// `reserveRows(GaussianDirect.self, …)` scheitert bereits beim Kompilieren.
// Variante für Schritt 4 der Lernübung `addon-modules` (siehe CHANGELOG.md, Einträge zu `experiment/addon-modules`).


enum Filter: CaseIterable { case parity, residues }

/// Basis: jeder Suchweg.
protocol SearchPath {
    static var name: String { get }
}
/// Fähigkeit: Der Suchweg zählt Tripel.
protocol CountsTriplets: SearchPath {}
/// Fähigkeit: Der Suchweg sammelt Paare in einer Seitenpaartabelle → Reservierung möglich.
protocol UsesSidePairTable: SearchPath {}
/// Fähigkeit: Der Suchweg akzeptiert Filter; welche, legt er selbst fest (Pflicht).
protocol AcceptsFilters: SearchPath {
    static var filters: Set<Filter> { get }
}

enum EuclidDirect: CountsTriplets { static let name = "euclid/direct" }
enum EuclidSidePairs: CountsTriplets, UsesSidePairTable { static let name = "euclid/side-pairs" }
enum BruteForceDirect: AcceptsFilters {
    static let name = "brute-force/direct"
    static let filters: Set<Filter> = [.parity, .residues]
}
enum BruteForceSidePairs: CountsTriplets, UsesSidePairTable, AcceptsFilters {
    static let name = "brute-force/side-pairs"
    static let filters: Set<Filter> = [.parity, .residues]
}
enum GaussianDirect: CountsTriplets { static let name = "gaussian/direct" }   // keine Tabelle → keine Reservierung
enum GaussianSidePairs: CountsTriplets, UsesSidePairTable { static let name = "gaussian/side-pairs" }

/// Compiler-Schutz: Reservierung gibt es nur für Wege MIT Tabelle.
func reserveRows<P: UsesSidePairTable>(_ path: P.Type, capacity: Int) -> String { "\(P.name): reserviere \(capacity)" }

/// Laufzeit: Die Fähigkeitstabelle entsteht aus den Konformitäten, nicht aus einer Hand-Tabelle.
let paths: [any SearchPath.Type] = [EuclidDirect.self, EuclidSidePairs.self, BruteForceDirect.self,
                                    BruteForceSidePairs.self, GaussianDirect.self, GaussianSidePairs.self]

@main struct Demo {
    static func main() {
        for p in paths {
            let triplets = p is any CountsTriplets.Type
            let table = p is any UsesSidePairTable.Type
            let filters = (p as? any AcceptsFilters.Type)?.filters.count ?? 0
            print("\(p.name): tripletCount \(triplets ? "ja" : "–"), sidePairCapacity \(table ? "ja" : "–"), Filter \(filters)")
        }
        print(reserveRows(GaussianSidePairs.self, capacity: 4))
        // print(reserveRows(GaussianDirect.self, capacity: 4))  // Fehler beim Kompilieren: keine Tabelle
    }
}
