import EulerZiegelCore
import Foundation

/// Gemeinsames, versioniertes Suchprofil für CLI und GUI.
struct RunProfile: Codable, Equatable, Sendable {
	/// Im Dateiformat unterstützte Suchverfahren.
	enum Strategy: String, Codable, Sendable {
		case euclid
		case bruteForce = "brute-force"
	}

	/// Im Dateiformat unterstützte Paritätsstrategien.
	enum Parity: String, Codable, Sendable {
		case none
		case oddStride = "odd-stride"
	}

	var version = 1
	var name = "Standard"
	var start = 1
	var end = 1_000
	var strategy: Strategy = .euclid
	var parity: Parity = .oddStride
    static let defaultWorkers = 1
    static let defaultRangeSize = 100_000
    var workers: Int = defaultWorkers
    var rangeSize: Int = defaultRangeSize

    /// Erstellt die gemeinsame Bereichskonfiguration für CLI und GUI.
    /// - Returns: Geprüfte Workerzahl und Bereichsgröße.
    /// - Throws: Ein Core-Konfigurationsfehler bei nicht positiven Werten.
    func parallelConfiguration() throws -> BrickScanParallelConfiguration {
        try BrickScanParallelConfiguration(rangeSize: rangeSize, maximumConcurrentTasks: workers)
    }

	/// Übersetzt die Dateidarstellung in die bestehende Core-API.
	var coreStrategy: BrickSearchStrategy {
		switch strategy {
		case .euclid: .euclid
		case .bruteForce:
			.bruteForce(parity: parity == .none ? .none : .oddStride)
		}
	}

	/// Prüft Formatversion, Namen und Suchbereich vor dem Verwenden oder Speichern.
	/// - Throws: Ein verständlicher Fehler bei ungültigen Einstellungen.
	func validate() throws {
        guard workers > 0, rangeSize > 0 else {
            throw ProfileError(message: "Workerzahl und Bereichsgröße müssen größer als null sein.")
        }
        guard version == 1 else {
			throw ProfileError(
				message:
					"Profilversion \(version) wird nicht unterstützt. Erwartet wird Version 1."
			)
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
    /// Liest Version-1-Profile; nur fehlende Parallelitätsfelder erhalten Standards.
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
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
	let message: String
	var errorDescription: String? { message }
}
