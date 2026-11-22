import EulerZiegelCore
import Foundation

/// Gemeinsames, versioniertes Suchprofil für CLI und GUI.
struct RunProfile: Codable, Equatable, Sendable {
	/// Im Dateiformat unterstützte Suchverfahren.
	enum Strategy: String, Codable, Sendable {
		case euclid
		case bruteForce = "brute-force"
        case sidePair = "side-pair"
	}

	/// Im Dateiformat unterstützte Paritätsstrategien.
	enum Parity: String, Codable, Sendable {
		case none
		case oddStride = "odd-stride"
	}

    enum Generator: String, Codable, Sendable {
        case mn
        case bruteForce = "brute-force"
    }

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

    var version = 2
	var name = "Standard"
	var start = 1
	var end = 1_000
	var strategy: Strategy = .sidePair
	var parity: Parity = .oddStride
    static let defaultWorkers = 1
    static let defaultRangeSize = 100_000
    var workers: Int = defaultWorkers
    var rangeSize: Int = defaultRangeSize
    var generator: Generator = .mn
    var filters: Filters = .none

    /// Eindeutige Algorithmusauswahl für CLI und GUI.
    var coreAlgorithm: BrickSearchAlgorithm {
        switch strategy {
        case .euclid: .euclid
        case .bruteForce: .bruteForce(parity: parity == .none ? .none : .oddStride)
        case .sidePair:
            .sidePair(generator: generator == .mn ? .mn : .bruteForce, filters: filters.coreFilters)
        }
    }

    /// Erstellt die gemeinsame Bereichskonfiguration für CLI und GUI.
    /// - Returns: Geprüfte Workerzahl und Bereichsgröße.
    /// - Throws: Ein Core-Konfigurationsfehler bei nicht positiven Werten.
    func parallelConfiguration() throws -> BrickScanParallelConfiguration {
        try BrickScanParallelConfiguration(rangeSize: rangeSize, maximumConcurrentTasks: workers)
    }

	/// Prüft Formatversion, Namen und Suchbereich vor dem Verwenden oder Speichern.
	/// - Throws: Ein verständlicher Fehler bei ungültigen Einstellungen.
	func validate() throws {
        guard workers > 0, rangeSize > 0 else {
            throw ProfileError(message: "Workerzahl und Bereichsgröße müssen größer als null sein.")
        }
        guard version == 2 else {
			throw ProfileError(
				message:
					"Profilversion \(version) wird nicht unterstützt. Erwartet wird Version 2."
			)
		}
        guard strategy == .sidePair || workers == 1 else {
            throw ProfileError(message: "Euklid und direkte Brute Force erlauben derzeit nur einen Worker.")
        }
        guard filters == .none || (strategy == .sidePair && generator == .bruteForce) else {
            throw ProfileError(message: "Filter wirken nur bei SidePair mit Brute-Force-Generator.")
        }
        guard strategy == .sidePair || generator == .mn else {
            throw ProfileError(message: "Generatorwahl ist nur bei SidePair erlaubt.")
        }
		guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
		else {
			throw ProfileError(message: "Bitte einen Profilnamen angeben.")
		}
		guard start > 0, end >= start else {
			throw ProfileError(
				message:
					"Der Startwert muss positiv sein; der Endwert darf nicht kleiner sein."
			)
		}
	}
}

extension RunProfile {
    /// Liest Version 2 und migriert Version 1 auf die bisher verwendete Seitenpaarsuche.
    /// - Parameter decoder: Decoder des gespeicherten Profils.
    /// - Throws: DecodingError bei fehlenden Pflichtfeldern oder ungültigen Feldtypen.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        version = try values.decode(Int.self, forKey: .version)
        name = try values.decode(String.self, forKey: .name)
        start = try values.decode(Int.self, forKey: .start)
        end = try values.decode(Int.self, forKey: .end)
        strategy = try values.decode(Strategy.self, forKey: .strategy)
        parity = try values.decode(Parity.self, forKey: .parity)
        workers = try values.contains(.workers)
            ? values.decode(Int.self, forKey: .workers) : Self.defaultWorkers
        rangeSize = try values.contains(.rangeSize)
            ? values.decode(Int.self, forKey: .rangeSize) : Self.defaultRangeSize
        if version == 1 {
            guard strategy != .sidePair else {
                throw ProfileError(message: "side-pair benötigt Profilversion 2.")
            }
            generator = strategy == .euclid ? .mn : .bruteForce
            filters = strategy == .bruteForce && parity == .oddStride ? .parity : .none
            strategy = .sidePair
            version = 2
        } else {
            generator = try values.contains(.generator)
                ? values.decode(Generator.self, forKey: .generator) : .mn
            filters = try values.contains(.filters)
                ? values.decode(Filters.self, forKey: .filters) : .none
        }
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
	let message: String
	var errorDescription: String? { message }
}
