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

    /// Vom Standard abweichende Optionen eines Profils, z. B. `parity=on, residues=on`.
    /// - Parameter profile: Laufprofil.
    /// - Returns: Abweichende Optionen; leer, wenn alle Achsen auf ihrem Standard stehen.
    static func changedOptions(_ profile: RunProfile) -> String {
        guard let path = profile.search.path, let resolved = try? path.resolve(profile.search.options) else {
            return selectedOptions(profile)
        }
        return path.options.compactMap { axis in
            let value = resolved[axis.key] ?? axis.defaultValue
            return value == axis.defaultValue ? nil : "\(axis.key)=\(value)"
        }
        .joined(separator: ", ")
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
