import EulerZiegelCore
import Foundation

/// Sichtbare Namen und Erklärungen der Task-Priorität für CLI und GUI.
extension EulerCore.Priority {
    /// Sichtbarer Name, z. B. „Nebenher“.
    var title: String {
        switch self {
        case .foreground: String(localized: "Vordergrund")
        case .alongside: String(localized: "Nebenher")
        case .idle: String(localized: "Bildschirmschoner")
        }
    }

    /// Kurze Erklärung der Wirkung.
    var help: String {
        switch self {
        case .foreground: String(localized: "Volle Rechenleistung; andere Programme warten eher.")
        case .alongside: String(localized: "Rechnet neben anderer Arbeit, etwa einem Xcode-Build, und lässt ihr Vorrang.")
        case .idle: String(localized: "Rechnet nur, wenn der Rechner sonst nichts zu tun hat; deutlich langsamer.")
        }
    }
}
