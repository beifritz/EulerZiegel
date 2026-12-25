import Foundation
import EulerZiegelCore

/// Textdarstellung der Fähigkeiten je Suchweg für CLI und GUI.
enum CapabilityText {
    /// Kurzname eines Suchwegs, z. B. `brute-force/direct`.
    /// - Parameters:
    ///   - algorithm: Verfahren.
    ///   - mode: Ausführungsart.
    /// - Returns: Name aus den Rohwerten des Profilformats.
    static func pathName(_ algorithm: EulerCore.Algorithm, _ mode: EulerCore.Mode) -> String {
        "\(algorithm.rawValue)/\(mode.rawValue)"
    }

    /// Optionsachsen eines Suchwegs, z. B. `lowerBound=off/on, parity=off/on, residues=off/on`.
    /// - Parameter path: Suchweg.
    /// - Returns: Achsen mit zulässigen Werten; `–` ohne Achsen.
    static func axes(_ path: EulerCore.Path) -> String {
        path.options.isEmpty ? "–" : path.options.map { "\($0.key)=\($0.values.joined(separator: "/"))" }.joined(separator: ", ")
    }

    /// Gewählte Optionen eines Profils mit Standards, z. B. `lowerBound=on, parity=on, residues=off`.
    /// - Parameter profile: Laufprofil.
    /// - Returns: Optionen oder `–` ohne Achsen; bei ungültiger Auswahl die Rohwerte.
    static func selectedOptions(_ profile: RunProfile) -> String {
        guard let path = profile.search.path else { return "–" }
        guard let resolved = try? path.resolve(profile.search.options) else {
            return profile.search.options.values.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ", ")
        }
        return path.options.isEmpty ? "–" : path.options.map { "\($0.key)=\(resolved[$0.key] ?? $0.defaultValue)" }.joined(separator: ", ")
    }

    /// Tabelle aller Suchwege mit Optionen, Art der Primitivsuche und wegabhängigen Add-ons.
    ///
    /// Spalte `primitiv`: `schnell` mit eigenem Schnellpfad, `Filter` mit gefilterter voller Suche.
    /// - Returns: Mehrzeiliger Text im Markdown-Tabellenformat.
    static func table() -> String {
        let pathAddOns = EulerCore.AddOn.allCases.filter { !$0.isGeneral }
        var lines = ["| Suchweg | Optionen | primitiv | " + pathAddOns.map(\.rawValue).joined(separator: " | ") + " |",
                     "| --- | --- | --- | " + pathAddOns.map { _ in "---" }.joined(separator: " | ") + " |"]
        for path in EulerCore.Path.all {
            let cells = pathAddOns.map { path.addOns.contains($0) ? "ja" : "–" }
            lines.append("| \(path.id)\(path.isPreferred ? " (bevorzugt)" : "") | \(axes(path)) | \(path.searchesPrimitiveBricks ? "schnell" : "Filter") | " + cells.joined(separator: " | ") + " |")
        }
        let general = EulerCore.AddOn.allCases.filter(\.isGeneral).map(\.rawValue).joined(separator: ", ")
        lines.append("Allgemein (alle Suchwege): \(general)")
        lines.append("Standard: \(EulerCore.Configuration.defaultAlgorithm.rawValue)/\(EulerCore.Configuration.defaultMode.rawValue); ohne Ausführungsart gilt der bevorzugte Weg des Verfahrens")
        lines.append("Standardwerte: " + EulerCore.Path.all.flatMap(\.options).reduce(into: [String: String]()) { $0[$1.key] = $1.defaultValue }
            .sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ", "))
        return lines.joined(separator: "\n")
    }

    /// Suchwege, die ein Add-on unterstützen, z. B. für Hinweistexte.
    /// - Parameter addOn: Add-on.
    /// - Returns: Kennungen der Suchwege, durch Komma getrennt.
    static func paths(supporting addOn: EulerCore.AddOn) -> String {
        EulerCore.Path.all.filter { $0.addOns.contains(addOn) }.map(\.id).joined(separator: ", ")
    }

    /// Eingeschaltete Add-ons des Profils, die beim gewählten Suchweg wirkungslos sind.
    /// - Parameter profile: Laufprofil.
    /// - Returns: Wirkungslose Add-ons; leer bei ungültiger Konfiguration.
    static func ineffective(_ profile: RunProfile) -> [EulerCore.AddOn] {
        guard let configuration = try? profile.configuration() else { return [] }
        return profile.coreAddOns().ineffective(for: configuration)
    }

    /// Hinweis auf wirkungslose Add-ons.
    /// - Parameter profile: Laufprofil.
    /// - Returns: z. B. `wirkungslos bei brute-force/direct: tripletCount, sidePairCapacity`, sonst nil.
    static func ineffectiveHint(_ profile: RunProfile) -> String? {
        let addOns = ineffective(profile)
        guard !addOns.isEmpty else { return nil }
        let names = addOns.map(\.rawValue).joined(separator: ", ")
        return String(localized: "wirkungslos bei \(pathName(profile.search.algorithm, profile.search.mode)): \(names)")
    }
}
