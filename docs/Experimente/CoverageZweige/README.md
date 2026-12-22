# Nur von Tests erreichte Quellbereiche

Stand 380329b, 15.12.2026. Alle 429 Unit-Tests bestanden. Zwei Vergleiche mit
demselben Testprofil und je 144 separaten CLI-Aufrufen ergaben dieselben Positionen.

## Befund nach Prüfung der Aufrufer

Vier interne Stellen haben im untersuchten Stand ausschließlich Testnutzer.
Die Zeilen beziehen sich auf den genannten Commit. [VI] Alle vier Vorschläge
wurden zur Umsetzung freigegeben.

## Kontrolllauf nach der Bereinigung

Alle 430 Unit-Tests bestanden. Dieselben 144 CLI-Aufrufe ergaben 1.631 vergleichbare
Positionen. Von 1.484 Testtreffern blieben 53 ohne CLI-Treffer. Die vier unten
aufgeführten Stellen sind im Produktivcode entfallen. Der SQLite-Test liest Status,
Zähler und Differenzen direkt aus den Tabellen über eine schreibgeschützte Verbindung.
Ein zusätzlicher Test prüft fehlende und überzählige Ziegel innerhalb derselben Prüfung.

## Ausgangsbefund

| Fundstelle unter `Sources/` | Aufrufer und Vorschlag [CA] |
|---|---|
| `Core/Algorithms/BruteForce/BruteForceDirectSearch.swift:67–68` | Nur Tests lassen `largestEdges` weg, darunter die Referenzsuche in `CoreTests.swift:45–46` und die Filtertests in `SidePairSearchTests.swift:471,485`. Der reguläre Einstieg `scanRange` liefert immer einen Bereich. Den Parameter intern verpflichtend machen und in Tests den vollständigen Bereich übergeben. |
| `Core/API/EulerCore.swift:135–137` | Nur `CoreTests.swift:178` und `SidePairSearchTests.swift:182,219,246` nutzen die Überladung mit eigener Worker-Erzeugung. Diese Tests können direkt `RangeExecutor.batches` aufrufen. Der öffentliche Einstieg mit Add-ons bleibt bestehen. |
| `Core/AddOns/RuntimeHooks.swift:61` | Nur `SidePairSearchTests.swift:456` liest den konstanten Wert `nil`. Der produktive Worker liest die Statistik am konkreten `FilterCountingHooks`. Prüfen, ob die Protokollanforderung und die leeren Getter in `RuntimeHooks` und `NoHooks` entfallen können. Der Test für Batches ohne Statistik bleibt wichtig. |
| `Configuration/BrickStoreSQLite.swift:423–436` | Nur `CheckTests.swift:77,93,150` liest über `checks(series:)` gespeicherte Prüfergebnisse zurück. Den Testleser ins Test-Target verlagern und die gespeicherten Zeilen dort unabhängig prüfen. Die produktive Prüfung und das Speichern von Differenzen bleiben bestehen. |

## Einordnung der übrigen Treffer

- `RunProfile.Run.span` und `ScanViewModel.init(batchSearch:)` dienen auch der SwiftUI-Vorschau
  in `ScanView.swift:364–366`. Der Profilexport nutzt `RunProfileStore.encode` und die
  zugehörigen Encoder. `snapshotIfAvailable()` nutzt die GUI für den Fortschritt.
- `Brick.multiples(upTo:)` und `BrickSearchContract.edges` haben im Repository nur
  Testaufrufer. Beide gehören zur öffentlichen API. Das gilt auch für die
  Standardargumente der Suchkonfiguration. Externe Aufrufer sind hier nicht messbar.
- Die CLI validiert Add-ons vor der Suche. Direkte Core-Aufrufer können ungültige
  Werte an `EulerCore.batches` übergeben. Daher ist auch dessen Fehlerpfad relevant.
- Tests erzeugen absichtlich inkonsistente SQLite-Bestände, abweichende Prüfungen,
  überlappende Bereiche, Abbrüche und Rechenrandfälle. Solche Schutzpfade behalten.
  Die temporäre Datenbank umgeht zudem den Standardpfad im Benutzerverzeichnis.

## Methode und Grenzen

| Gemeinsame Quellen | Dateien | Vergleichbare Positionen | Von Tests erreicht | Davon ohne CLI-Treffer |
|---|---:|---:|---:|---:|
| Core | 35 | 957 | 907 | 23 |
| Configuration | 11 | 602 | 510 | 44 |
| CLIOptions | 1 | 90 | 82 | 0 |
| Gesamt | 47 | 1.649 | 1.499 | 67 |

Das Swift-Profil liefert keine separaten Branch-Zähler. Aus `llvm-cov export`
werden die Startpositionen gezählter Regionen ohne Lücken nach Dateipfad, Zeile
und Spalte verglichen. Eine Funktion kann mehrere Positionen beitragen.
Eine nur in Tests beobachtete Position ist ein Prüfhinweis. Erst die Suche nach
Aufrufern in Produktivcode, Vorschauen und Tests erlaubt die obige Einordnung.
Die GUI wurde anhand des Quellcodes geprüft. Für `ScanViewModel.swift` fehlt ein
CLI-Gegenstück. Dateien außerhalb des Test-Targets gehen nicht in den Vergleich ein.

## Wiederholen

1. Im Schema `EulerZiegelCLI` alle Unit-Tests mit aktivierter Coverage ausführen.
   Den instrumentierten Debug-Stand bis zum Vergleich unverändert lassen.
2. Im Projektstamm mit Python ab 3.9 den eigenen Xcode-Buildordner angeben.

```sh
python3 docs/Experimente/CoverageZweige/coverage-zweige.py "$HOME/Library/Developer/Xcode/DerivedData/EulerZiegel-<Kennung>/Build"
```

Bei mehreren Profilen den Pfad zur passenden `Coverage.profdata` als zweites
Argument übergeben. Das [Skript](coverage-zweige.py) liest die Testdaten direkt
aus `Build/ProfileData` und verwendet die zugehörigen Binärdateien unter
`Build/Products/Debug`. Es prüft die Exitcodes der CLI, führt die Profile mit
`llvm-profdata` zusammen und listet die abweichenden Positionen je Datei auf.

Der Vergleich umfasst alle sechs Suchwege und Optionskombinationen, Add-ons,
Teilbereiche, Grenzwerte, Profile, Eingabefehler, Ablage und Gegenprüfung.
Rohprofile und SQLite-Dateien der CLI liegen in einem temporären Verzeichnis.
