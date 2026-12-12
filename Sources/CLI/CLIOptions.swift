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
        var progressOverride: Bool?
        var addOnsOverride: Bool?
        var cancellationOverride: Bool?
        var filterStatisticsOverride: Bool?
        var signpostsOverride: Bool?
        var tripletCountOverride: Bool?
        var sidePairCapacityOverride: Int?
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
            case "--side-pair-capacity":
                guard let number = try? Int(value, format: .number), number >= 0 else {
                    throw ProfileError(message: "Seitenpaar-Reservierung erwartet eine nichtnegative ganze Zahl.")
                }
                sidePairCapacityOverride = number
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
            case "--progress", "--add-ons", "--cancellation", "--triplet-count", "--filter-stats", "--signposts":
                guard value == "on" || value == "off" else {
                    throw ProfileError(message: "'\(argument)' erwartet on oder off.")
                }
                switch argument {
                case "--progress": progressOverride = value == "on"
                case "--add-ons": addOnsOverride = value == "on"
                case "--cancellation": cancellationOverride = value == "on"
                case "--filter-stats": filterStatisticsOverride = value == "on"
                case "--signposts": signpostsOverride = value == "on"
                default: tripletCountOverride = value == "on"
                }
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
						"--profile kann nicht mit Suchargumenten kombiniert werden (Ausgabe- und Add-on-Optionen sind erlaubt)."
				)
			}
			profile = try RunProfileStore.load(
				from: URL(fileURLWithPath: profilePath)
			)
		}
        if let progressOverride { profile.addOns.general.progress = progressOverride }
        if let addOnsOverride { profile.addOns.enabled = addOnsOverride }
        if let cancellationOverride { profile.addOns.general.cancellation = cancellationOverride }
        if let filterStatisticsOverride { profile.addOns.path.filterStatistics = filterStatisticsOverride }
        if let signpostsOverride { profile.addOns.general.signposts = signpostsOverride }
        if let tripletCountOverride { profile.addOns.path.tripletCount = tripletCountOverride }
        if let sidePairCapacityOverride { profile.addOns.path.sidePairCapacity = sidePairCapacityOverride }
		let configuration = try profile.configuration()
		return CLIOptions(profile: profile, configuration: configuration, showAll: showAll)
	}
}
