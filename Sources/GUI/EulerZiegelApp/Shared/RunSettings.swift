import EulerZiegelCore

/// Einstellungen, mit denen ein Lauf gestartet wurde; spätere Änderungen im Editor wirken erst beim nächsten Start.
struct RunSettings {
    /// Tatsächlich gerechnete Konfiguration, bei gespeicherten Läufen ohne bereits gesicherte Kanten.
    let configuration: EulerCore.Configuration
    let addOns: RunProfile.AddOns
}
