import EulerZiegelCore

/// Textdarstellung der Fähigkeiten je Suchweg für CLI und GUI.
enum CapabilityText {
    /// Alle existierenden Suchwege in fester Reihenfolge.
    static let paths: [(algorithm: BrickSearchAlgorithm, mode: BrickSearchMode)] = [
        (.euclid, .direct), (.euclid, .sidePairs), (.bruteForce, .direct), (.bruteForce, .sidePairs), (.gaussian, .direct), (.gaussian, .sidePairs)
    ]

    /// Kurzname eines Suchwegs, z. B. `brute-force/direct`.
    /// - Parameters:
    ///   - algorithm: Verfahren.
    ///   - mode: Ausführungsart.
    /// - Returns: Name aus den Rohwerten des Profilformats.
    static func pathName(_ algorithm: BrickSearchAlgorithm, _ mode: BrickSearchMode) -> String {
        "\(algorithm.rawValue)/\(mode.rawValue)"
    }

    /// Tabelle aller Suchwege mit Filtern und wegabhängigen Add-ons.
    /// - Returns: Mehrzeiliger Text im Markdown-Tabellenformat.
    static func table() -> String {
        let pathAddOns = BrickSearchAddOn.allCases.filter { !$0.isGeneral }
        var lines = ["| Suchweg | Filter | " + pathAddOns.map(\.rawValue).joined(separator: " | ") + " |",
                     "| --- | --- | " + pathAddOns.map { _ in "---" }.joined(separator: " | ") + " |"]
        for path in paths {
            guard let capabilities = BrickSearchCapabilities.of(algorithm: path.algorithm, mode: path.mode) else { continue }
            var filters: [String] = []
            if capabilities.filters.contains(.parity) { filters.append("parity") }
            if capabilities.filters.contains(.residues) { filters.append("residues") }
            let cells = pathAddOns.map { capabilities.addOns.contains($0) ? "ja" : "–" }
            lines.append("| \(pathName(path.algorithm, path.mode)) | \(filters.isEmpty ? "–" : filters.joined(separator: ", ")) | "
                         + cells.joined(separator: " | ") + " |")
        }
        let general = BrickSearchAddOn.allCases.filter(\.isGeneral).map(\.rawValue).joined(separator: ", ")
        lines.append("Allgemein (alle Suchwege): \(general)")
        return lines.joined(separator: "\n")
    }

    /// Eingeschaltete Add-ons des Profils, die beim gewählten Suchweg wirkungslos sind.
    /// - Parameter profile: Laufprofil.
    /// - Returns: Wirkungslose Add-ons; leer bei ungültiger Konfiguration.
    static func ineffective(_ profile: RunProfile) -> [BrickSearchAddOn] {
        guard let configuration = try? profile.configuration() else { return [] }
        return profile.coreAddOns().ineffective(for: configuration)
    }

    /// Hinweis auf wirkungslose Add-ons.
    /// - Parameter profile: Laufprofil.
    /// - Returns: z. B. `wirkungslos bei brute-force/direct: tripletCount, sidePairCapacity`, sonst nil.
    static func ineffectiveHint(_ profile: RunProfile) -> String? {
        let addOns = ineffective(profile)
        guard !addOns.isEmpty else { return nil }
        return "wirkungslos bei \(pathName(profile.search.algorithm, profile.search.mode)): "
            + addOns.map(\.rawValue).joined(separator: ", ")
    }
}
