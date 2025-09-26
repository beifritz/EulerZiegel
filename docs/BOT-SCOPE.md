# BOT-SCOPE: Welche Dateien der Assistent lesen soll

Ziel: Der Xcode-Chat-Assistent (CA) soll **nur relevante Dateien** betrachten, damit Kontext/Tokens geschont werden.
Diese Liste ist eine *Allowlist* (erlaubt) plus *Skiplist* (ausschließen).

---

## 1) ALLOWLIST (Standard)
**Nur diese Pfade/Dateien zuerst anbieten/öffnen:**

- **README.md**
- **docs/**
  - `Assistant-Guide.md`
  - `GOALS.md`
  - `WORKFLOW-GUIDE.md`
  - `KURZEL.md`
- **EulerZiegel/CLI/**
  - `main.swift`
  - `EulerZiegelCLI.swift`
  - `AppController.swift`
  - `CLIOptions.swift`
- **sources/** (*Kernlogik*)
  - `EulerZiegel.swift`
  - `Triplet.swift`, `Triplets.swift`, `TripletIterator.swift`
  - `Brick.swift`, `Bricks.swift`
  - `Edge.swift`, `Edges.swift`
  - `Scalar.swift`
  - `Extentions.swift`, `Global.swift`

> Hinweis: Reicht diese Liste nicht, kann CA explizit **weitere Dateien anfordern** (mit Begründung).

---

## 2) SKIPLIST (vorerst NICHT laden)
**Diese Verzeichnisse/Dateien nur auf Nachfrage öffnen:**

- `EulerZiegel/GUI/Assets.xcassets/**` (groß, binär/JSON-artig, selten relevant)
- `misc/**` (Datensätze, Listen, Chatverläufe)
- `Tests/**` (nur wenn Tests geschrieben/geändert werden)
- `sources/C/**` (C-Brücke/QuakeFastInvSqrt – nur wenn Thema)
- temporäre oder OS-/IDE-Dateien: `.DS_Store`, `__MACOSX/**`, `DerivedData/**`
- große Artefakte/Archive/Medien: `*.zip`, `*.tar*`, `*.png`, `*.jpg`

### misc/ Policy (vom WebBot initial vorgegeben)
- misc/ dient als Schnittstelle für projektfremde Dateien.
- Unterordner wie misc/WB-OpenAI und misc/WB-Claude bleiben leer (nur temporäre Ablage). Nichts daraus versionieren.

