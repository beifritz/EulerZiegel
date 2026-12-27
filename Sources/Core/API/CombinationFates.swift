extension EulerCore {
    /// Schicksal einer Kantenkombination a > b > c in einem Suchweg: der erste Filterschritt, der
    /// sie verwirft, oder der Fund.
    ///
    /// Die verworfenen Fälle entsprechen den Feldern der gewichteten Filterstatistik
    /// (`lowerBoundCombinations`, `parityCombinations`, `residueCombinations`, `squareCombinations`).
    public enum CombinationFate: String, CaseIterable, Sendable {
        /// Unter der Unterkante des Suchwegs (fest oder dynamisch).
        case lowerBound
        /// Zwei ungerade Kanten in einer Fläche (Paritätsfilter).
        case parity
        /// Unmöglicher Quadratrest modulo 16 einer Flächendiagonale (Residuenfilter).
        case residue
        /// Eine Flächendiagonale ist nicht ganzzahlig (Quadratprüfung).
        case square
        /// Primitiver Ziegel.
        case brick
        /// Ziegel mit ggT > 1; die Suche verwirft ihn.
        case nonPrimitive
    }

    /// Schicksal jeder Kantenkombination eines Suchauftrags, aus den Regeln des Suchwegs berechnet,
    /// ohne Suchlauf.
    ///
    /// Grundlage des Suchraumbilds. Die Berechnung nutzt dieselben Regeltypen wie die Suche; ihre
    /// Zählung stimmt mit der gewichteten Filterstatistik eines Laufs überein. Nur für Suchwege
    /// mit `EulerCore.Path.classifiesCombinations`.
    public struct CombinationFates: Sendable {
        /// Untergrenze aller Kanten des Suchauftrags.
        public let minimum: Edge
        private let classifier: CombinationClassifier

        /// Wählt die Regeln des Suchwegs einmal für den Suchauftrag.
        /// - Parameter configuration: Geprüfte Suchkonfiguration; Untergrenze und Optionen gelten.
        /// - Returns: nil, wenn der Suchweg das Schicksal nicht berechnen kann.
        public init?(configuration: EulerCore.Configuration) {
            guard let path = SearchPaths.type(algorithm: configuration.algorithm, mode: configuration.mode)
                    as? any ClassifiesCombinations.Type,
                  let classifier = try? path.classifier(configuration) else { return nil }
            self.minimum = configuration.edges.lowerBound
            self.classifier = classifier
        }

        /// Schicksal der ganzen Säule (a, b, alle c), wenn schon das Paar scheitert.
        /// - Parameters:
        ///   - a: Größte Kante, höchstens `EulerCore.maximumEdge`.
        ///   - b: Mittlere Kante, größer als `minimum`.
        /// - Returns: Unterkante, Parität, Residuen oder Quadratprüfung des Paars; nil bei ganzzahligem
        ///   Paar, dann entscheiden die c einzeln (`fate(a:b:c:)`).
        /// - Precondition: a > b > `minimum`.
        public func pairFate(a: Edge, b: Edge) -> CombinationFate? {
            precondition(a > b && b > minimum && a <= EulerCore.maximumEdge,
                         "Paar außerhalb von a > b > Untergrenze")
            return classifier.pair(a, b)
        }

        /// Schicksal einer Kantenkombination.
        /// - Parameters:
        ///   - a: Größte Kante, höchstens `EulerCore.maximumEdge`.
        ///   - b: Mittlere Kante.
        ///   - c: Kleinste Kante, mindestens `minimum`.
        /// - Returns: Erster verwerfender Filterschritt oder der Fund.
        /// - Precondition: a > b > c ≥ `minimum`.
        public func fate(a: Edge, b: Edge, c: Edge) -> CombinationFate {
            precondition(a > b && b > c && c >= minimum && a <= EulerCore.maximumEdge,
                         "Kantenkombination außerhalb von a > b > c ≥ Untergrenze")
            return classifier.pair(a, b) ?? classifier.edge(a, b, c)
        }
    }
}

/// Schicksalsberechnung eines Suchwegs in zwei Stufen wie die Suche: erst das Paar (a, b), dann
/// die dritte Kante c eines ganzzahligen Paars.
struct CombinationClassifier: Sendable {
    /// Schicksal eines scheiternden Paars; nil bei ganzzahligem Paar.
    let pair: @Sendable (Edge, Edge) -> EulerCore.CombinationFate?
    /// Schicksal von c bei ganzzahligem Paar (a, b).
    let edge: @Sendable (Edge, Edge, Edge) -> EulerCore.CombinationFate
}
