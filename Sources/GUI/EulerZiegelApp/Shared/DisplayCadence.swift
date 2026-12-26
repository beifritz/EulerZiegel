import Foundation

/// Takte, in denen Scan und Prüfung ihre Laufanzeige erneuern.
///
/// Der Core liefert bei kleinen Paketen tausende Teilstücke je Sekunde. Die Anzeige übernimmt
/// sie gebündelt und zeichnet in wenigen festen Takten neu, damit Zahlen und Balken lesbar
/// bleiben und der Haupt-Thread nicht zum Engpass wird. Gegen springende Breiten hilft der
/// Takt nicht; dafür sorgen feste Stellenzahlen in der Formatierung.
enum DisplayCadence {
    /// Übernahme der Lieferungen aus dem Eingang (`ScanInbox`, `CheckInbox`) und Laufzeit
    /// in der Kopfzeile; schnell genug, dass Pause und Laufzeit sofort reagieren.
    static let intake: Duration = .milliseconds(100)
    /// Ergebnistabelle; neue Ziegel erscheinen zügig, ohne die Tabelle je Lieferung neu zu sortieren.
    static let table: Duration = .milliseconds(300)
    /// Aktivitätsanzeige, Phasen, „Dimensionen“ und „Filterstatistik“; ruhig genug zum Lesen.
    static let activity: Duration = .milliseconds(500)
}

