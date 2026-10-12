## Vorgaben
- wir arbeiten scrittweise, die aufgaben arbeiten wir von oben nach unten ab, teilweise codeänderungen ausführen oder entscheidungen treffen
- antworte immer auf deutsch
- antworte mit wenig Text
- alle files Sources/Core/\*.swift, sind altlasten haben kein Target mehr
- lese README.md und deren verlinkung
## Nächste Schritte (ausführbare Aufgabenliste)

1. Core-API finalisieren (Hotpath, minimal)
• Ziel: Triplet, Brick, MathHelpers, EuclidParameters, EuclidTripletGenerator, EulerCore-Fassade vollständig und konsistent.
• Schritte:
   • Prüfe, dass folgende Dateien vorhanden und im Target „Core“ eingebunden sind:
      • Sources/Core/CoreAPI/Triplet.swift (a,b Katheten; c Hyp; high/low computed; Hotpath-Init)
      • Sources/Core/CoreAPI/Brick.swift (kanonisch, branch-optimierte Sortierung; Hotpath-Init)
      • Sources/Core/CoreAPI/MathHelpers.swift (gcd, residueGate, isSquare, ±, gcd_variadic/varadic, Edge-Shims, xTriplet/xBrick)
      • Sources/Core/CoreAPI/EuclidParameters.swift
      • Sources/Core/CoreAPI/EuclidTripletGenerator.swift
      • Sources/Core/CoreAPI/EulerCore.swift (Facade)
   • Build in Debug, dann Release (ohne Warnungen).

2. Core-Impl Leg-Sharing (einfach, ohne teure Checks)
• Ziel: Minimal lauffähige Brick-Erzeugung.
• Schritte:
   • Sources/Core/CoreImpl/ScanSkeleton.swift:
      • Funktion generateTriplets(aStart:aEnd:): vorhanden.
      • Funktion buildBricks(aStart:aEnd:): Tripel nach Kathete gruppieren, Paare bilden, Brick erzeugen.
   • EulerCore.runScan(from:to:) auf buildBricks verdrahten.
   • Build testen; optional Duplikate filtern (Set über (a,b,c)).

3. CLI minimal (KISS)
• Ziel: Ausführbares Kommando, das die Pipeline testet.
• Schritte:
   • Sources/CLI anlegen (Executable Target „EulerCLI“, falls nicht vorhanden).
   • Datei Sources/CLI/main.swift:
      • CommandLine-Parsing minimal (oder fixe Werte): ruft EulerCore.runScan(from:to:) auf.
      • Ausgabe: Anzahl Tripel/Bricks, ggf. erste 3 Bricks printen.
   • Build & Run (Debug).

4. GUI minimal startbar
• Ziel: App startet, zeigt einfache Statusansicht.
• Schritte:
   • Sources/GUI (App Target) sicherstellen.
   • View mit Button „Scan“ (fixe Range), zeigt Anzahl Bricks.
   • Core als Dependency verlinken.
   • Run (Simulator), Start/Stop reicht.

5. Verzeichnisstruktur aufräumen (dauerhaft)
• Ziel: Klare Grundstruktur, Altlasten neutral.
• Schritte:
   • Unter Sources/: CLI, Core, GUI beibehalten.
   • Sources/Core/*.swift (Altlasten) bleiben ohne Target; bei Bedarf löschen/archivieren (Ordner Legacy/).
   • Core: nur CoreAPI/CoreImpl aktiv; Experimental unter Core/Experimental (ohne Target).
   • README.md verlinkt auf Glossar/Assistant-Guide/ProjectNotes (prüfen/aktualisieren).

6. Doc-Kommentare (Minimal)
• Ziel: Kopfkommentare über Public-APIs ergänzen/angleichen.
• Schritte:
   • ///-Header in Triplet, Brick, EulerCore, MathHelpers (öffentliche Funktionen).
   • Kurz: Überblick; Parameters; Returns.

7. Tests (klein, schnell)
• Ziel: Basisqualität, ohne Overhead.
• Schritte:
   • Tests/CoreTests/… anlegen.
   • Unit: gcd, residueGate, isSquare (3–5 Fälle).
   • EuclidTripletGenerator: erste 2–3 Tripel validieren.
   • Build & Test.

8. Performance-Check (kurz)
• Ziel: Keine groben Ausreißer, Hotpath ok.
• Schritte:
   • Release-Build (-O) kurz laufen lassen (kleiner Range).
   • Evtl. @inlinable prüfen; keine unnötigen Allokationen.

9. Optional: Duplikat-Filter + einfache Metriken
• Ziel: saubere Ergebnismenge, Basismetriken für CLI.
• Schritte:
   • In buildBricks: Set zur Duplikatelimination.
   • CLI: Zeitmessung (Date.now), Anzahl Tripel/Bricks, Dauer printen.

Agent-Hinweise (für Auto-Edit/Codex)
• Diese Aufgaben sind idempotent und in kleinen, klaren Edits strukturiert.
• Jeder Schritt referenziert exakte Pfade und Zieldateien.
• Nach jedem Schritt: Build (Cmd+B) oder Test (Cmd+U).
• Falls „apply changes“ inaktiv ist: Snippets ausgeben, manuell einfügen.
