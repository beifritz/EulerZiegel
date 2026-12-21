import Foundation
import EulerZiegelCore

/// Sicherungsstand eines Laufs mit Ablage für die Aktivitätsanzeige.
struct SaveStatus: Equatable {
    /// Zeitpunkt des letzten erfolgreichen Schreibens; nil, solange noch nichts gesichert ist.
    var lastSaved: Date?
    /// Berechnete, noch nicht gesicherte Kanten.
    var openEdges = 0

    /// Übernimmt gesicherte Bereiche. Die Meldungen „berechnet“ und „gesichert“ erreichen
    /// den MainActor nicht immer geordnet; „offen“ bleibt daher ≥ 0.
    /// - Parameter ranges: Gesicherte Bereiche eines Schreibvorgangs.
    mutating func saved(_ ranges: [ClosedRange<Edge>]) {
        lastSaved = .now
        openEdges = max(0, openEdges - ranges.reduce(0) { $0 + $1.count })
    }
}
