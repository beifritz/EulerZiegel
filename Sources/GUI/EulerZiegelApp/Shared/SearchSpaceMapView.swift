import SwiftUI
import EulerZiegelCore

/// Suchraumbild „Millimeterpapier“: ein Feld je Paar (a, b), a nach rechts, b nach oben.
///
/// Jedes Feld steht für die Säule aller c; seine Farbe ist das Schicksal der Säule
/// (`SearchSpaceMap.Column`) in den Farben des Speicherbalkens der Filterstatistik. Felder unter
/// der Untergrenze bleiben grau. Der Zeiger zeigt Feld und Schicksal in einer Zeile unter dem Bild.
struct SearchSpaceMapView: View {
    let picture: Picture

    @State private var hovered: Field?
    /// Kantenlänge des gezeichneten Bilds für die Umrechnung des Zeigers.
    @State private var currentWidth: CGFloat = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            let map = picture.map
            Canvas { context, size in
                let cell = size.width / CGFloat(map.upper)
                let scale = CGAffineTransform(scaleX: cell, y: cell)
                context.fill(picture.background.applying(scale), with: .color(.secondary.opacity(0.15)))
                for (column, path) in picture.paths {
                    context.fill(path.applying(scale), with: .color(column.color))
                }
                // Ziegel sind einzelne Felder; ein Ring macht sie bei kleinen Feldern sichtbar.
                for center in picture.brickCenters {
                    let point = center.applying(scale)
                    let dot = max(cell, 3)
                    let ring = max(cell * 2, 7)
                    context.fill(Path(ellipseIn: CGRect(x: point.x - dot, y: point.y - dot, width: 2 * dot, height: 2 * dot)),
                                 with: .color(SearchSpaceMap.Column.brick.color))
                    context.stroke(Path(ellipseIn: CGRect(x: point.x - ring, y: point.y - ring, width: 2 * ring, height: 2 * ring)),
                                   with: .color(.primary), lineWidth: 1.5)
                }
                if let hovered, let rect = Picture.rect(a: hovered.a, b: hovered.b, upper: map.upper) {
                    context.stroke(Path(rect.applying(scale)), with: .color(.primary), lineWidth: 1)
                }
            }
            // Zeiger und Größe am Canvas selbst, damit die Koordinaten zum Bild passen.
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { currentWidth = $0 }
            .onContinuousHover { phase in
                switch phase {
                case .active(let location): hovered = picture.field(at: location, width: currentWidth)
                case .ended: hovered = nil
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 520, alignment: .leading)
            .accessibilityLabel("Suchraumbild der Paare (a, b) bis \(map.upper)")
            Text(hoverText)
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(hovered == nil ? .secondary : .primary)
            if map.isTruncated {
                Text("Ausschnitt bis \(SearchSpaceMap.maximumEdge)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            legend
        }
    }

    /// Zeile unter dem Bild; ohne Zeiger ein Hinweis, damit die Höhe gleich bleibt.
    private var hoverText: String {
        let map = picture.map
        guard let hovered else { return String(localized: "Feld zeigen: a nach rechts, b nach oben, jedes Feld eine Säule aller c") }
        guard let column = map.column(a: hovered.a, b: hovered.b) else {
            return String(localized: "a = \(hovered.a), b = \(hovered.b): unter der Untergrenze")
        }
        switch column {
        case .pair, .brick, .nonPrimitive:
            return String(localized: "a = \(hovered.a), b = \(hovered.b): \(column.label)")
        case .lowerBound, .parity, .residue, .square:
            return String(localized: "a = \(hovered.a), b = \(hovered.b): \(column.label), \(hovered.b - map.minimum) Kantenkombinationen")
        }
    }

    /// Farben mit Feldanzahl, in fester Reihenfolge; Farben ohne Feld entfallen.
    private var legend: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), alignment: .leading)], alignment: .leading, spacing: 4) {
            ForEach(SearchSpaceMap.Column.allCases, id: \.self) { column in
                if let count = picture.map.fieldCounts[column], count > 0 {
                    Label {
                        Text("\(column.label) \(count)")
                    } icon: {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(column.color)
                            .frame(width: 8, height: 8)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .font(.caption)
        .monospacedDigit()
    }

    /// Feld (a, b) unter dem Zeiger.
    struct Field: Equatable {
        let a: EulerZiegelCore.Edge
        let b: EulerZiegelCore.Edge
    }

    /// Bild mit vorbereiteten Flächen je Farbe in Feldeinheiten; außerhalb des MainActor erzeugt,
    /// damit Zeigerbewegungen nur die Skalierung neu zeichnen.
    struct Picture: Sendable {
        let map: SearchSpaceMap
        /// Alle Felder a > b als graue Grundfläche.
        let background: Path
        /// Eine Fläche je Säulenfarbe.
        let paths: [(SearchSpaceMap.Column, Path)]
        /// Mittelpunkte der Felder mit Ziegel in Feldeinheiten.
        let brickCenters: [CGPoint]

        init(map: SearchSpaceMap) {
            self.map = map
            var background = Path()
            var paths: [SearchSpaceMap.Column: Path] = [:]
            var brickCenters: [CGPoint] = []
            if map.upper >= 2 {
                for a in 2...map.upper {
                    // Felder b < a einer Kante als ein Streifen.
                    background.addRect(CGRect(x: CGFloat(a - 1), y: CGFloat(map.upper - a + 1), width: 1, height: CGFloat(a - 1)))
                    for b in 1..<a {
                        guard let column = map.column(a: a, b: b), let rect = Self.rect(a: a, b: b, upper: map.upper) else { continue }
                        paths[column, default: Path()].addRect(rect)
                        if column == .brick { brickCenters.append(CGPoint(x: rect.midX, y: rect.midY)) }
                    }
                }
            }
            self.background = background
            self.brickCenters = brickCenters
            self.paths = SearchSpaceMap.Column.allCases.compactMap { column in paths[column].map { (column, $0) } }
        }

        /// Feld (a, b) in Feldeinheiten; y wächst nach unten, b nach oben.
        static func rect(a: EulerZiegelCore.Edge, b: EulerZiegelCore.Edge, upper: EulerZiegelCore.Edge) -> CGRect? {
            guard a >= 1, b >= 1, a <= upper, b < a else { return nil }
            return CGRect(x: CGFloat(a - 1), y: CGFloat(upper - b), width: 1, height: 1)
        }

        /// Feld unter einem Punkt der Ansicht.
        /// - Parameters:
        ///   - location: Punkt in der Ansicht.
        ///   - width: Kantenlänge des Bilds.
        /// - Returns: Feld mit b < a, sonst nil.
        func field(at location: CGPoint, width: CGFloat) -> Field? {
            guard width > 0 else { return nil }
            let cell = width / CGFloat(map.upper)
            let a = Int(location.x / cell) + 1
            let b = map.upper - Int(location.y / cell)
            guard a >= 1, a <= map.upper, b >= 1, b < a else { return nil }
            return Field(a: a, b: b)
        }
    }
}

extension SearchSpaceMap.Column {
    /// Farbe wie der Abschnitt desselben Schicksals im Speicherbalken.
    var color: Color {
        switch self {
        case .lowerBound: FilterStatisticsText.CombinationSegment.Kind.lowerBound.color
        case .parity: FilterStatisticsText.CombinationSegment.Kind.parity.color
        case .residue: FilterStatisticsText.CombinationSegment.Kind.residue.color
        case .square: FilterStatisticsText.CombinationSegment.Kind.square.color
        case .pair: FilterStatisticsText.CombinationSegment.Kind.pairCheck.color
        case .nonPrimitive: FilterStatisticsText.CombinationSegment.Kind.nonPrimitive.color
        case .brick: FilterStatisticsText.CombinationSegment.Kind.brick.color
        }
    }
}

#Preview("Brute Force direkt bis 250") {
    let configuration = try? EulerCore.Configuration(from: 1, to: 250, algorithm: .bruteForce, mode: .direct,
                                                      options: ["lowerBound": "on", "parity": "on", "residues": "on"])
    if let configuration, let map = SearchSpaceMap(configuration: configuration) {
        SearchSpaceMapView(picture: .init(map: map))
            .padding()
            .frame(width: 560)
    }
}
