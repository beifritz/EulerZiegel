import Foundation

extension BrickSearch {
    /// Stabiler Suchvertrag eines Laufs: was genau gesucht wurde.
    ///
    /// Grundlage für Herkunft und Vollständigkeit gespeicherter Ergebnisse. Zwei Läufe
    /// mit gleichem Vertrag liefern für denselben Bereich dieselben Ziegel. Workerzahl,
    /// Bereichsgröße und Add-ons gehören nicht dazu, weil sie Ergebnisse nicht ändern.
    public struct Contract: Sendable, Hashable, Codable {
        /// Suchweg, z. B. `gaussian/direct`.
        public let path: String
        /// Vollständige Optionen (jede Achse mit Wert, auch Standards).
        public let options: BrickSearch.Options
        /// Kleinste erlaubte Kante.
        public let lowerEdge: Edge
        /// Größte erlaubte Kante.
        public let upperEdge: Edge
        /// Version des Core, z. B. `0.3.0 (7)`.
        public let coreVersion: String

        /// Globale Kantengrenzen.
        public var edges: ClosedRange<Edge> { lowerEdge...upperEdge }

        /// Erstellt einen Vertrag; normalerweise über `BrickSearch.Configuration.contract`.
        /// - Parameters:
        ///   - path: Suchweg-Kennung.
        ///   - options: Vollständige Optionen.
        ///   - edges: Globale Kantengrenzen.
        ///   - coreVersion: Core-Version.
        public init(path: String, options: BrickSearch.Options, edges: ClosedRange<Edge>, coreVersion: String = EulerCore.version) {
            self.path = path
            self.options = options
            self.lowerEdge = edges.lowerBound
            self.upperEdge = edges.upperBound
            self.coreVersion = coreVersion
        }
    }
}

extension BrickSearch.Configuration {
    /// Suchvertrag dieser Konfiguration.
    public var contract: BrickSearch.Contract {
        BrickSearch.Contract(path: path.id, options: options, edges: edges)
    }
}

extension EulerCore {
    /// Version des Core aus dem Framework-Bundle, z. B. `0.3.0 (7)`.
    public static let version: String = {
        let info = Bundle(for: BundleToken.self).infoDictionary
        let marketing = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(marketing) (\(build))"
    }()
}

extension EulerCore {
    /// Git-Stand des Quellbaums beim Bauen, z. B. `v0.3.0-25-g1234abcd5678-dirty`; nil ohne Git.
    ///
    /// Die Build-Phase „Build-Info“ des Core schreibt ihn als `EZGitRevision` in das
    /// Info.plist des Frameworks (`git describe --tags --always --dirty`).
    /// Gehört nicht zum Suchvertrag, weil er Ergebnisse nicht ändert.
    public static let gitRevision: String? = {
        let value = Bundle(for: BundleToken.self).infoDictionary?["EZGitRevision"] as? String ?? ""
        return value.isEmpty ? nil : value
    }()
}

/// Anker für das Framework-Bundle.
private final class BundleToken {}
