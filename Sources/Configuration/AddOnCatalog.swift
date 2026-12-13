import EulerZiegelCore

/// Beschreibende Daten eines Add-ons für Profil, CLI und GUI.
///
/// Verfügbarkeit je Suchweg kommt weiterhin aus `BrickSearchCapabilities`;
/// der Katalog beschreibt nur Bedienung und Darstellung.
struct AddOnDescriptor {
    /// Art des Einstellwerts mit Zugriff auf das Profilfeld.
    enum Kind {
        /// Schalter `on|off`.
        case toggle(WritableKeyPath<RunProfile.AddOns, Bool>)
        /// Nichtnegative ganze Zahl; 0 schaltet das Add-on ab.
        case count(WritableKeyPath<RunProfile.AddOns, Int>)
    }

    /// Core-Add-on, auf das sich die Beschreibung bezieht.
    let addOn: BrickSearchAddOn
    /// CLI-Option, z. B. `--triplet-count`.
    let cliOption: String
    /// Beschriftung im GUI-Formular.
    let guiLabel: String
    /// Kurzname in der CLI-Einstellungsübersicht.
    let shortLabel: String
    /// Ob die GUI das Add-on als eigenes Bedienelement zeigt.
    let showsInGUI: Bool
    /// Art und Profilfeld.
    let kind: Kind

    /// JSON-Schlüssel im Block `addOns.general` bzw. `addOns.path`.
    var jsonKey: String { addOn.rawValue }
    /// Ob das Add-on für alle Suchwege gilt (Block `general`).
    var isGeneral: Bool { addOn.isGeneral }

    /// Ob das Add-on in den Einstellungen eingeschaltet ist.
    /// - Parameter addOns: Add-on-Einstellungen eines Profils.
    /// - Returns: Schalterwert bzw. Zahl größer 0.
    func isActive(in addOns: RunProfile.AddOns) -> Bool {
        switch kind {
        case .toggle(let keyPath): addOns[keyPath: keyPath]
        case .count(let keyPath): addOns[keyPath: keyPath] > 0
        }
    }

    /// Wert in der CLI-Einstellungsübersicht, z. B. `an` oder `4`.
    /// - Parameter addOns: Add-on-Einstellungen eines Profils.
    /// - Returns: Formatierter Wert.
    func displayValue(in addOns: RunProfile.AddOns) -> String {
        switch kind {
        case .toggle(let keyPath): addOns[keyPath: keyPath] ? "an" : "aus"
        case .count(let keyPath): "\(addOns[keyPath: keyPath])"
        }
    }

    /// Erwartetes Argument in der CLI-Hilfe.
    var cliValueHint: String {
        switch kind {
        case .toggle: "on|off"
        case .count: "<Int>"
        }
    }
}

/// Einzige Beschreibung aller Add-ons; CLI-Einlesen, `--help`, Einstellungsübersicht
/// und GUI-Abschnitte leiten sich daraus ab. Das Profilformat bleibt unverändert.
enum AddOnCatalog {
    /// Alle Add-ons in der Reihenfolge von `BrickSearchAddOn.allCases`.
    static var all: [AddOnDescriptor] {
        [
            AddOnDescriptor(addOn: .cancellation, cliOption: "--cancellation", guiLabel: "Abbruchprüfung", shortLabel: "Abbruch",
                            showsInGUI: false, kind: .toggle(\.general.cancellation)),
            AddOnDescriptor(addOn: .progress, cliOption: "--progress", guiLabel: "Fortschritt erfassen", shortLabel: "Fortschritt",
                            showsInGUI: true, kind: .toggle(\.general.progress)),
            AddOnDescriptor(addOn: .signposts, cliOption: "--signposts", guiLabel: "Signposts für Instruments", shortLabel: "Signposts",
                            showsInGUI: true, kind: .toggle(\.general.signposts)),
            AddOnDescriptor(addOn: .tripletCount, cliOption: "--triplet-count", guiLabel: "Tripelzahl erfassen", shortLabel: "Tripelzahl",
                            showsInGUI: true, kind: .toggle(\.path.tripletCount)),
            AddOnDescriptor(addOn: .sidePairCapacity, cliOption: "--side-pair-capacity", guiLabel: "Seitenpaar-Reservierung",
                            shortLabel: "Seitenpaar-Reservierung", showsInGUI: true, kind: .count(\.path.sidePairCapacity)),
            AddOnDescriptor(addOn: .filterStatistics, cliOption: "--filter-stats", guiLabel: "Filterstatistik erfassen",
                            shortLabel: "Filterstatistik", showsInGUI: true, kind: .toggle(\.path.filterStatistics))
        ]
    }

    /// Add-ons aller Suchwege.
    static var general: [AddOnDescriptor] { all.filter(\.isGeneral) }
    /// Wegabhängige Add-ons.
    static var path: [AddOnDescriptor] { all.filter { !$0.isGeneral } }

    /// Sucht die Beschreibung zu einer CLI-Option.
    /// - Parameter cliOption: Option, z. B. `--filter-stats`.
    /// - Returns: Beschreibung oder nil.
    static func descriptor(cliOption: String) -> AddOnDescriptor? {
        all.first { $0.cliOption == cliOption }
    }

    /// Hilfezeile einer Gruppe, z. B. `--progress on|off  --signposts on|off`.
    /// - Parameter descriptors: Add-ons der Gruppe.
    /// - Returns: Optionen mit erwarteten Werten, durch zwei Leerzeichen getrennt.
    static func helpLine(_ descriptors: [AddOnDescriptor]) -> String {
        descriptors.map { "\($0.cliOption) \($0.cliValueHint)" }.joined(separator: "  ")
    }

    /// Einstellungsübersicht einer Gruppe, z. B. `Abbruch an, Fortschritt an`.
    /// - Parameters:
    ///   - descriptors: Add-ons der Gruppe.
    ///   - addOns: Add-on-Einstellungen eines Profils.
    /// - Returns: Kurznamen mit Werten, durch Komma getrennt.
    static func summary(_ descriptors: [AddOnDescriptor], in addOns: RunProfile.AddOns) -> String {
        descriptors.map { "\($0.shortLabel) \($0.displayValue(in: addOns))" }.joined(separator: ", ")
    }
}
