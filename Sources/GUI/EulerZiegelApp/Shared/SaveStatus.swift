import Foundation
import EulerZiegelCore

/// Sicherungsstand eines Laufs mit Ablage für die Aktivitätsanzeige.
///
/// Storage übergibt ein Ergebnis zuerst dem Schreibpuffer und meldet es dann als berechnet;
/// eine Sicherung kann daher vor der Meldung „berechnet“ eintreffen. Beide Seiten werden
/// deshalb getrennt summiert, „offen“ ist ihre Differenz.
struct SaveStatus: Equatable {
    /// Zeitpunkt des letzten erfolgreichen Schreibens; nil, solange noch nichts gesichert ist.
    var lastSaved: Date?
    private var computedEdges = 0
    private var savedEdges = 0

    init(lastSaved: Date? = nil) {
        self.lastSaved = lastSaved
    }

    /// Berechnete, noch nicht gesicherte Kanten; vorübergehend voraus gesicherte zählen nicht.
    var openEdges: Int { max(0, computedEdges - savedEdges) }

    /// Zählt berechnete Kanten.
    /// - Parameter edges: Kantenzahl eines berechneten Ergebnisses.
    mutating func computed(_ edges: Int) {
        computedEdges += edges
    }

    /// Übernimmt gesicherte Bereiche.
    /// - Parameter ranges: Gesicherte Bereiche eines Schreibvorgangs.
    mutating func saved(_ ranges: [ClosedRange<Edge>]) {
        lastSaved = .now
        savedEdges += ranges.reduce(0) { $0 + $1.count }
    }
}
