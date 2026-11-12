import Foundation
import EulerZiegelCore

/// Verarbeitet entweder einzelne Suchargumente oder ein gespeichertes Profil.
struct CLIOptions {
    let profile: RunProfile
    let showAll: Bool

    var start: Int { profile.start }
    var end: Int { profile.end }
    var strategy: BrickSearchStrategy { profile.coreStrategy }
    var strategyName: String {
        profile.strategy == .euclid ? "euclid" : "brute-force/\(profile.parity.rawValue)"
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
                    throw ProfileError(message: "Genau einen Profilpfad angeben.")
                }
                profilePath = value
            case "--start", "--end":
                guard let number = Int(value) else {
                    throw ProfileError(message: "'\(argument)' erwartet eine ganze Zahl.")
                }
                if argument == "--start" { profile.start = number } else { profile.end = number }
                hasSearchArguments = true
            case "--strategy":
                guard let strategy = RunProfile.Strategy(rawValue: value) else {
                    throw ProfileError(message: "Unbekannte Strategie: \(value). Erlaubt: euclid, brute-force.")
                }
                profile.strategy = strategy
                hasSearchArguments = true
            case "--parity":
                guard let parity = RunProfile.Parity(rawValue: value) else {
                    throw ProfileError(message: "Unbekannte Parität: \(value). Erlaubt: none, odd-stride.")
                }
                profile.parity = parity
                hasSearchArguments = true
            default:
                throw ProfileError(message: "Unbekanntes Argument: \(argument).")
            }
            index += 2
        }

        if let profilePath {
            guard !hasSearchArguments else {
                throw ProfileError(message: "--profile kann nicht mit --start, --end, --strategy oder --parity kombiniert werden.")
            }
            profile = try RunProfileStore.load(from: URL(fileURLWithPath: profilePath))
        }
        try profile.validate()
        return CLIOptions(profile: profile, showAll: showAll)
    }
}
