import EulerZiegelCore
import Foundation

/// Verarbeitet entweder einzelne Suchargumente oder ein gespeichertes Profil.
struct CLIOptions {
	let profile: RunProfile
	let showAll: Bool

	var start: Int { profile.start }
	var end: Int { profile.end }
	var algorithm: BrickSearchAlgorithm { profile.coreAlgorithm }
	var strategyName: String {
        switch profile.strategy {
        case .euclid: "euclid"
        case .bruteForce: "brute-force/\(profile.parity.rawValue)"
        case .sidePair: "side-pair/\(profile.generator.rawValue)/\(profile.filters.rawValue)"
        }
	}

	/// Liest CLI-Argumente und lädt bei Bedarf das Profil.
	/// - Parameter arguments: Argumente ohne Programmnamen.
	/// - Returns: Validierte Such- und Ausgabeoptionen.
	/// - Throws: Ein Argument-, Datei- oder Profilfehler.
	static func parse(_ arguments: [String]) throws -> CLIOptions {
		var profile = RunProfile(end: 100)
		var profilePath: String?
		var hasSearchArguments = false
        var explicitOptions: Set<String> = []
		var showAll = false
		var index = 0

		while index < arguments.count {
			let argument = arguments[index]
			if argument == "--all" {
				showAll = true
				index += 1
				continue
			}
			guard index + 1 < arguments.count else {
				throw ProfileError(message: "Wert für '\(argument)' fehlt.")
			}
			let value = arguments[index + 1]
            explicitOptions.insert(argument)
			switch argument {
			case "--profile":
				guard profilePath == nil, !value.isEmpty else {
					throw ProfileError(
						message: "Genau einen Profilpfad angeben."
					)
				}
				profilePath = value
			case "--start", "--end", "--workers", "--range-size":
				guard let number = Int(value) else {
					throw ProfileError(
						message: "'\(argument)' erwartet eine ganze Zahl."
					)
				}
                switch argument {
                case "--start": profile.start = number
                case "--end": profile.end = number
                case "--workers": profile.workers = number
                default: profile.rangeSize = number
                }
				hasSearchArguments = true
			case "--strategy":
				guard let strategy = RunProfile.Strategy(rawValue: value) else {
					throw ProfileError(
						message:
							"Unbekannte Strategie: \(value). Erlaubt: euclid, brute-force, side-pair."
					)
				}
				profile.strategy = strategy
				hasSearchArguments = true
            case "--generator":
                guard let generator = RunProfile.Generator(rawValue: value) else {
                    throw ProfileError(message: "Generator muss mn oder brute-force sein.")
                }
                profile.generator = generator
                hasSearchArguments = true
            case "--filters":
                guard let filters = RunProfile.Filters(rawValue: value) else {
                    throw ProfileError(message: "Filter: none, parity, residues oder parity,residues.")
                }
                profile.filters = filters
                hasSearchArguments = true
			case "--parity":
				guard let parity = RunProfile.Parity(rawValue: value) else {
					throw ProfileError(
						message:
							"Unbekannte Parität: \(value). Erlaubt: none, odd-stride."
					)
				}
				profile.parity = parity
				hasSearchArguments = true
			default:
				throw ProfileError(
					message: "Unbekanntes Argument: \(argument)."
				)
			}
			index += 2
		}

		if let profilePath {
			guard !hasSearchArguments else {
				throw ProfileError(
					message:
						"--profile kann nicht mit Suchargumenten kombiniert werden (nur --all ist zusätzlich erlaubt)."
				)
			}
			profile = try RunProfileStore.load(
				from: URL(fileURLWithPath: profilePath)
			)
		}
        if profilePath == nil {
            if explicitOptions.contains("--parity"), profile.strategy != .bruteForce {
                throw ProfileError(message: "--parity ist nur für direkte brute-force erlaubt.")
            }
            if explicitOptions.contains("--generator"), profile.strategy != .sidePair {
                throw ProfileError(message: "--generator ist nur für side-pair erlaubt.")
            }
            if explicitOptions.contains("--filters"),
               !(profile.strategy == .sidePair && profile.generator == .bruteForce) {
                throw ProfileError(message: "--filters ist nur für side-pair mit brute-force-Generator erlaubt.")
            }
        }
		try profile.validate()
		return CLIOptions(profile: profile, showAll: showAll)
	}
}
