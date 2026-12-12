/// Einzelnes Add-on eines Suchlaufs.
public enum BrickSearchAddOn: String, CaseIterable, Sendable {
    /// Abbruchprüfung innerhalb eines Bereichs.
    case cancellation
    /// Arbeitsstand je Bereich.
    case progress
    /// Signpost-Intervalle für Instruments.
    case signposts
    /// Tripel- bzw. Seitenpaarzahl.
    case tripletCount
    /// Reservierte Plätze je Seitenpaarzeile.
    case sidePairCapacity
    /// Zählwerte der Brute-Force-Filter.
    case filterStatistics

    /// Ob das Add-on für alle Suchwege gilt.
    public var isGeneral: Bool {
        switch self {
        case .cancellation, .progress, .signposts: true
        case .tripletCount, .sidePairCapacity, .filterStatistics: false
        }
    }
}

/// Was ein Suchweg (Algorithmus und Ausführungsart) unterstützt.
///
/// Einzige Quelle für Filter- und Add-on-Verfügbarkeit; Konfiguration, CLI und
/// GUI leiten ihre Prüfungen und Anzeigen daraus ab.
public struct BrickSearchCapabilities: Sendable, Equatable {
    /// Zulässige optionale Filter.
    public let filters: BrickSearchFilters
    /// Wirksame Add-ons.
    public let addOns: Set<BrickSearchAddOn>

    /// Liefert die Fähigkeiten eines Suchwegs.
    /// - Parameters:
    ///   - algorithm: Mathematisches Verfahren.
    ///   - mode: Ausführungsart.
    /// - Returns: Fähigkeiten oder nil, wenn der Suchweg nicht existiert.
    public static func of(algorithm: BrickSearchAlgorithm, mode: BrickSearchMode) -> BrickSearchCapabilities? {
        let general: Set<BrickSearchAddOn> = [.cancellation, .progress, .signposts]
        switch (algorithm, mode) {
        case (.euclid, .direct):
            return Self(filters: [], addOns: general.union([.tripletCount]))
        case (.euclid, .sidePairs), (.gaussian, .sidePairs):
            return Self(filters: [], addOns: general.union([.tripletCount, .sidePairCapacity]))
        case (.bruteForce, .direct):
            return Self(filters: [.parity, .residues], addOns: general.union([.filterStatistics]))
        case (.bruteForce, .sidePairs):
            return Self(filters: [.parity, .residues], addOns: general.union([.tripletCount, .sidePairCapacity, .filterStatistics]))
        case (.gaussian, .direct):
            return nil
        }
    }
}

extension BrickSearchConfiguration {
    /// Fähigkeiten des gewählten Suchwegs; eine geprüfte Konfiguration hat stets welche.
    public var capabilities: BrickSearchCapabilities {
        guard let capabilities = BrickSearchCapabilities.of(algorithm: algorithm, mode: mode) else {
            preconditionFailure("Geprüfte Konfiguration ohne Suchweg")
        }
        return capabilities
    }
}

extension BrickSearchAddOns {
    /// Eingeschaltete Add-ons, die beim gewählten Suchweg keine Wirkung haben.
    /// - Parameter configuration: Geprüfte Suchkonfiguration.
    /// - Returns: Wirkungslose Add-ons in fester Reihenfolge; leer bei ausgeschaltetem Hauptschalter.
    public func ineffective(for configuration: BrickSearchConfiguration) -> [BrickSearchAddOn] {
        guard enabled else { return [] }
        let active: [BrickSearchAddOn: Bool] = [
            .cancellation: cancellation, .progress: progress != nil, .signposts: signposts,
            .tripletCount: tripletCount, .sidePairCapacity: sidePairCapacity > 0, .filterStatistics: filterStatistics
        ]
        return BrickSearchAddOn.allCases.filter { active[$0] == true && !configuration.capabilities.addOns.contains($0) }
    }
}
