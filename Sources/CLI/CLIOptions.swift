import EulerZiegelCore
import Foundation

/// Verarbeitet entweder einzelne Suchargumente oder ein gespeichertes Profil.
struct CLIOptions {
	let profile: RunProfile
    let configuration: BrickSearchConfiguration
	let showAll: Bool

	var start: Edge { profile.run.start }
	var end: Edge { profile.run.end }
    var strategyName: String {
        let detail = profile.search.filters.rawValue
        return "\(profile.search.algorithm.rawValue)/\(profile.search.mode.rawValue)/\(detail)"
    }

	/// Liest CLI-Argumente und lädt bei Bedarf das Profil.
	/// - Parameter arguments: Argumente ohne Programmnamen.
	/// - Returns: Validierte Such- und Ausgabeoptionen.
	/// - Throws: Ein Argument-, Datei- oder Profilfehler.
	static func parse(_ arguments: [String]) throws -> CLIOptions {
		var profile = RunProfile(end: 100)
		var profilePath: String?
		var hasSearchArguments = false
		var showAll = false
        var addOnsOverride: Bool?
        // Einzelne Add-ons aus dem Katalog; werden nach dem Laden eines Profils angewandt.
        var addOnOverrides: [(inout RunProfile.AddOns) -> Void] = []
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
			switch argument {
			case "--profile":
				guard profilePath == nil, !value.isEmpty else {
					throw ProfileError(
						message: "Genau einen Profilpfad angeben."
					)
				}
				profilePath = value
			case "--start", "--end", "--workers", "--range-size":
				guard let number = try? Int(value, format: .number) else {
					throw ProfileError(
						message: "'\(argument)' erwartet eine ganze Zahl."
					)
				}
                switch argument {
                case "--start": profile.run.start = number
                case "--end": profile.run.end = number
                case "--workers": profile.run.workers = number
                default: profile.run.rangeSize = number
                }
				hasSearchArguments = true
            case "--algo":
                guard let algorithm = BrickSearchAlgorithm(rawValue: value) else {
                    throw ProfileError(message: "Algorithmus muss euclid, brute-force oder gaussian sein.")
                }
                profile.search.algorithm = algorithm
                hasSearchArguments = true
            case "--mode":
                guard let mode = BrickSearchMode(rawValue: value) else {
                    throw ProfileError(message: "Modus muss direct oder side-pairs sein.")
                }
                profile.search.mode = mode
                hasSearchArguments = true
            case "--filters":
                guard let filters = RunProfile.Filters(rawValue: value) else {
                    throw ProfileError(message: "Filter: none, parity, residues oder parity,residues.")
                }
                profile.search.filters = filters
                hasSearchArguments = true
            case "--add-ons":
                guard value == "on" || value == "off" else {
                    throw ProfileError(message: "'\(argument)' erwartet on oder off.")
                }
                addOnsOverride = value == "on"
			default:
                guard let descriptor = AddOnCatalog.descriptor(cliOption: argument) else {
                    throw ProfileError(message: "Unbekanntes Argument: \(argument).")
                }
                switch descriptor.kind {
                case .toggle(let keyPath):
                    guard value == "on" || value == "off" else {
                        throw ProfileError(message: "'\(argument)' erwartet on oder off.")
                    }
                    let isOn = value == "on"
                    addOnOverrides.append { $0[keyPath: keyPath] = isOn }
                case .count(let keyPath):
                    guard let number = try? Int(value, format: .number), number >= 0 else {
                        throw ProfileError(message: "\(descriptor.guiLabel) erwartet eine nichtnegative ganze Zahl.")
                    }
                    addOnOverrides.append { $0[keyPath: keyPath] = number }
                }
			}
			index += 2
		}

		if let profilePath {
			guard !hasSearchArguments else {
				throw ProfileError(
					message:
						"--profile kann nicht mit Suchargumenten kombiniert werden (Ausgabe- und Add-on-Optionen sind erlaubt)."
				)
			}
			profile = try RunProfileStore.load(
				from: URL(fileURLWithPath: profilePath)
			)
		}
        if let addOnsOverride { profile.addOns.enabled = addOnsOverride }
        for override in addOnOverrides { override(&profile.addOns) }
		let configuration = try profile.configuration()
		return CLIOptions(profile: profile, configuration: configuration, showAll: showAll)
	}
}
