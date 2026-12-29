// Erzeugt das README-Bild des Euler-Ziegels 240 × 117 × 44 in heller und dunkler Fassung.
//
// Aufruf aus dem Projektordner: swift docs/bilder/ziegel.swift docs/bilder
// Ergebnis: ziegel.png (hell) und ziegel-dunkel.png, je 752 × 296 px mit transparentem Hintergrund.
//
// Der Ziegel liegt flach (vorn a × c, Tiefe b) und ist nur als gestrichelter Umriss gezeichnet.
// Eingefärbt ist das Holzmodell an der verdeckten Ecke hinten unten links: drei rechtwinklige
// Dreiecke mit den Kanten 240, 117, 44, ihre Hypotenusen sind die Flächendiagonalen 267, 244, 125.

import AppKit
import SwiftUI

let a = 240.0, b = 117.0, c = 44.0
/// Bildbreite in Punkt; gerendert wird mit doppelter Auflösung.
let width = 376.0
/// Rand rundum zwischen Bildkante und Ziegel.
let margin = 24.0
/// Tiefe im Schrägbild: unter 45° auf die Hälfte verkürzt.
let depth = b * 0.5 * 0.5.squareRoot()
let scale = (width - 2 * margin) / (a + depth)
let height = (c + depth) * scale + 2 * margin

struct BrickWithModel: View {
    var body: some View {
        Canvas { context, _ in
            let w = a * scale, h = c * scale, d = depth * scale
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: margin + x, y: margin + d + h - y) }
            func triangle(_ points: [CGPoint]) -> Path { Path { $0.addLines(points); $0.closeSubpath() } }

            // Holzmodell an der verdeckten Ecke V und ihren Nachbarecken entlang a, b, c.
            let v = p(d, d), va = p(w + d, d), vb = p(0, 0), vc = p(d, h + d)
            let wood = [(triangle([v, va, vb]), Color(red: 0.95, green: 0.88, blue: 0.72)),
                        (triangle([v, va, vc]), Color(red: 0.92, green: 0.83, blue: 0.64)),
                        (triangle([v, vb, vc]), Color(red: 0.86, green: 0.75, blue: 0.55))]
            for (face, tone) in wood {
                context.fill(face, with: .color(tone))
            }

            // Die neun sichtbaren Ziegelkanten je einmal, leicht gestrichelt.
            let edges = Path { path in
                for (from, to) in [(p(0, 0), p(w, 0)), (p(w, 0), p(w, h)), (p(w, h), p(0, h)), (p(0, h), p(0, 0)),
                                   (p(0, h), p(d, h + d)), (p(d, h + d), p(w + d, h + d)), (p(w + d, h + d), p(w, h)),
                                   (p(w + d, h + d), p(w + d, d)), (p(w + d, d), p(w, 0))] {
                    path.move(to: from)
                    path.addLine(to: to)
                }
            }
            context.stroke(edges, with: .color(.primary.opacity(0.45)), style: StrokeStyle(lineWidth: 0.8, dash: [4, 3]))

            // Kanten und Hypotenusen des Modells durchgezogen.
            let model = Path { path in
                for end in [va, vb, vc] {
                    path.move(to: v)
                    path.addLine(to: end)
                }
                path.move(to: va)
                path.addLines([va, vb, vc, va])
            }
            context.stroke(model, with: .color(.brown.opacity(0.9)), style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))

            // Kantenlängen wie auf dem Modell: nahe der Ecke, Oberkante zur Kante. Jede Zahl beginnt
            // im selben Abstand zur Ecke und hält denselben Abstand zur Kante.
            let ink = Color(red: 0.42, green: 0.30, blue: 0.18)
            let fromCorner = 9.0, fromEdge = 3.0
            func label(_ text: String, along: CGVector, toward: CGVector, angle: Double) {
                let resolved = context.resolve(Text(verbatim: text).font(.system(size: 9)).foregroundStyle(ink))
                let size = resolved.measure(in: CGSize(width: 200, height: 50))
                let s = fromCorner + size.width / 2, n = fromEdge + size.height / 2
                let center = CGPoint(x: v.x + along.dx * s + toward.dx * n, y: v.y + along.dy * s + toward.dy * n)
                context.drawLayer { layer in
                    layer.translateBy(x: center.x, y: center.y)
                    layer.rotate(by: .degrees(angle))
                    layer.draw(resolved, at: .zero)
                }
            }
            let r = 0.5.squareRoot()
            label("240", along: CGVector(dx: 1, dy: 0), toward: CGVector(dx: 0, dy: 1), angle: 0)
            label("117", along: CGVector(dx: -r, dy: r), toward: CGVector(dx: r, dy: r), angle: -45)
            label("44", along: CGVector(dx: 0, dy: -1), toward: CGVector(dx: 1, dy: 0), angle: -90)
        }
        .frame(width: width, height: height)
    }
}

@MainActor func render(_ name: String, _ scheme: ColorScheme, into folder: String) throws {
    let renderer = ImageRenderer(content: BrickWithModel().environment(\.colorScheme, scheme))
    renderer.scale = 2
    guard let image = renderer.cgImage,
          let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
        fatalError("\(name): Rendern fehlgeschlagen")
    }
    try png.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name))
    print(name, image.width, "×", image.height)
}

let folder = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
try MainActor.assumeIsolated {
    try render("ziegel.png", .light, into: folder)
    try render("ziegel-dunkel.png", .dark, into: folder)
}
