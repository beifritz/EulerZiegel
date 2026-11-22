import EulerZiegelCore
import Foundation

/// Versioniertes Laufprofil; fachliche Suchregeln gehören dem Core.
struct RunProfile: Codable, Equatable, Sendable {
    /// Dateidarstellung der unabhängig kombinierbaren Seitenpaarfilter.
    enum Filters: String, Codable, Sendable {
        case none
        case parity
        case residues
        case parityAndResidues = "parity,residues"

        var coreFilters: BrickSidePairFilters {
            switch self {
            case .none: []
            case .parity: .parity
            case .residues: .residues
            case .parityAndResidues: [.parity, .residues]
            }
        }
    }

    var version = 3
    var name = "Standard"
    var start = 1
    var end = 1_000
    var algorithm = BrickSearchConfiguration.defaultAlgorithm
    var mode = BrickSearchConfiguration.defaultMode
    var parity = BrickSearchConfiguration.defaultParity
    var workers = BrickSearchConfiguration.defaultWorkers
    var rangeSize = BrickSearchConfiguration.defaultRangeSize
    var filters: Filters = .none

    /// Übersetzt das Profil in einen unveränderlichen, geprüften Suchauftrag.
    /// - Returns: Suchkonfiguration für CLI und GUI.
    /// - Throws: ProfileError mit einer verständlichen Konfigurationsmeldung.
    func configuration() throws -> BrickSearchConfiguration {
        do {
            return try BrickSearchConfiguration(
                from: start, to: end, algorithm: algorithm, mode: mode, parity: parity,
                filters: filters.coreFilters, workers: workers, rangeSize: rangeSize
            )
        } catch {
            throw ProfileError(message: error.localizedDescription)
        }
    }

    /// Prüft Dateimetadaten und lässt den Core die Suchwerte prüfen.
    /// - Throws: ProfileError bei ungültigem Profil.
    func validate() throws {
        guard version == 3 else {
            throw ProfileError(message: "Profilversion \(version) wird nicht unterstützt. Erwartet wird Version 3.")
        }
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ProfileError(message: "Bitte einen Profilnamen angeben.")
        }
        _ = try configuration()
    }
}

extension RunProfile {
    private enum CodingKeys: String, CodingKey {
        case version, name, start, end, algorithm, mode, parity, workers, rangeSize, filters
        case strategy, generator
    }

    /// Migriert ältere Profile ohne Änderung ihrer ursprünglichen Suchbedeutung.
    /// - Parameter decoder: Decoder der Profildatei.
    /// - Throws: DecodingError oder ProfileError bei ungültigen Daten.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let sourceVersion = try values.decode(Int.self, forKey: .version)
        guard (1...3).contains(sourceVersion) else {
            throw ProfileError(message: "Profilversion \(sourceVersion) wird nicht unterstützt.")
        }
        name = try values.decode(String.self, forKey: .name)
        start = try values.decode(Int.self, forKey: .start)
        end = try values.decode(Int.self, forKey: .end)
        parity = try values.decode(BruteForceParityStrategy.self, forKey: .parity)
        workers = try values.contains(.workers)
            ? values.decode(Int.self, forKey: .workers) : BrickSearchConfiguration.defaultWorkers
        rangeSize = try values.contains(.rangeSize)
            ? values.decode(Int.self, forKey: .rangeSize) : BrickSearchConfiguration.defaultRangeSize
        if sourceVersion == 3 {
            algorithm = try values.decode(BrickSearchAlgorithm.self, forKey: .algorithm)
            mode = try values.decode(BrickSearchMode.self, forKey: .mode)
            filters = try values.contains(.filters) ? values.decode(Filters.self, forKey: .filters) : .none
        } else {
            let strategy = try values.decode(String.self, forKey: .strategy)
            guard ["euclid", "brute-force", "side-pair"].contains(strategy),
                  sourceVersion == 2 || strategy != "side-pair" else {
                throw ProfileError(message: "Ungültige Strategie im Altprofil.")
            }
            if sourceVersion == 1 {
                algorithm = strategy == "euclid" ? .euclid : .bruteForce
                mode = .sidePairs
                filters = algorithm == .bruteForce && parity == .oddStride ? .parity : .none
            } else {
                let generator = try values.contains(.generator)
                    ? values.decode(String.self, forKey: .generator) : "mn"
                guard ["mn", "brute-force"].contains(generator),
                      strategy == "side-pair" || generator == "mn" else {
                    throw ProfileError(message: "Ungültiger Generator im Altprofil.")
                }
                mode = strategy == "side-pair" ? .sidePairs : .direct
                algorithm = strategy == "side-pair"
                    ? (generator == "mn" ? .euclid : .bruteForce)
                    : (strategy == "euclid" ? .euclid : .bruteForce)
                filters = try values.contains(.filters) ? values.decode(Filters.self, forKey: .filters) : .none
            }
        }
        version = 3
    }

    /// Schreibt ausschließlich das aktuelle Profilformat.
    /// - Parameter encoder: Zielencoder.
    /// - Throws: Fehler des Encoders.
    func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(version, forKey: .version)
        try values.encode(name, forKey: .name)
        try values.encode(start, forKey: .start)
        try values.encode(end, forKey: .end)
        try values.encode(algorithm, forKey: .algorithm)
        try values.encode(mode, forKey: .mode)
        try values.encode(parity, forKey: .parity)
        try values.encode(workers, forKey: .workers)
        try values.encode(rangeSize, forKey: .rangeSize)
        try values.encode(filters, forKey: .filters)
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
