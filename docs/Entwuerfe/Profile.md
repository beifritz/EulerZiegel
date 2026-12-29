# Profile sichten [VI]

Befundliste für M24, Stand 28.12.2026 (App 0.47.0). Befunde und Empfehlungen sind
Vorschläge [CA]; [VI] entscheidet je Zeile in der letzten Spalte.

**Ziel**

`Profiles/` enthält nur genutzte, gültige und benannte Laufprofile; jedes hat einen Zweck
(CLI, Tests, Experimente, Referenz). Ausrichtung wie bei M22: Ein fremder Leser auf GitHub
erkennt den Zweck jeder Datei. Ergebnisse ändern sich nicht.

**Umfang**

- Grundlage: die acht Dateien unter `Profiles/` und ihre Nutzer per Suche über Schemes,
  `Sources/`, `Tests/`, Skripte, `README.md` und `docs/`.
- Nicht im Umfang: die Profile eines Experiments (`docs/Experimente/iMac14-2/Profile/`) und
  die lokalen Spielprofile in `misc/Profiles/` (nicht in git).
- Alle acht Profile laden im aktuellen Format (Test `storedProfiles` prüft jede Datei unter
  `Profiles/` automatisch).
- Nur `Profiling.json` und `Coverage.json` haben eine `note`; die GUI zeigt sie beim Öffnen.
  Den Zweck der übrigen nennt bisher nur `docs/Profilformat.md`.

## Profile

| # | Datei | Inhalt | Nutzer | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- | --- | --- |
| P1 | CLI-Debug/Golden.json | Euklid direkt bis 1.000, 1 Worker | Scheme `EulerZiegelCLI` (Startargument), Glossar „Golden-Run“ | Behalten. || Wie empfohlen. |
| P2 | CLI-Debug/Coverage.json | Euklid SidePairs bis 1.000, Paketgröße 250 | Test `CLI-Debug-Coverage`, Experiment CoverageZweige, README | Behalten. || Wie empfohlen. |
| P3 | CLI-Debug/Parallel.json | Euklid SidePairs bis 10.000, 4 Worker | nur `docs/Profilformat.md` | **Raus**: kein Nutzer. Parallele SidePairs-Läufe prüfen die Unit-Tests (Worker-Test, Vergleich aller Suchwege). || Wie empfohlen. |
| P4 | CLI-Release/Compare.json | Brute Force direkt mit `lowerBound` bis 1.000, 1 Worker | nur `docs/Profilformat.md` | **Raus**: kein Nutzer. Den Vergleich mit Golden leistet der Test „Alle Suchwege liefern für begrenzte und schmale Bereiche dieselben Ergebnisse“ (bis 1.000, alle Suchwege). Liegt zudem unter `CLI-Release`, obwohl der Lauf Debug-Größe hat. || Wie empfohlen. |
| P5 | CLI-Release/Benchmark.json | Euklid SidePairs bis 10 Mio., 100 Worker | nur `docs/Profilformat.md` | **Raus**: kein Nutzer. Messläufe decken `Profiling.json` (Instruments), `100mil-Release.json` (Experiment) und die Performance-Tests ab. || Wie empfohlen. |
| P6 | CLI-Release/100mil-Release.json | Euklid SidePairs bis 100 Mio., 100 Worker | Experiment EuclidFortschritt (Skript und README) | Behalten; Dateiname bleibt wegen Skript und Forschungslog. Der Profilname `100mil-Release-12s` nennt eine überholte Laufzeit → `100mil-Release`. || Wie empfohlen. |
| P7 | CLI-Release/Profiling.json | Euklid SidePairs bis 100 Mio., 4 Worker, Signposts | Aktion „Profile“ beider CLI-Schemes, `CLIOptions` (`@executable_path`) | Behalten. || Wie empfohlen. |
| P8 | CoreTests/vergleich.json | Brute Force SidePairs mit `lowerBound` und `parity` bis 1.000 | README (Schnellstart), Test „Hinterlegtes Vergleichsprofil ist gültig“ | Behalten; Datei in `Vergleich.json` umbenennen wie alle anderen mit großem Anfangsbuchstaben. README und Tests mitziehen. || Wie empfohlen. |

## Inhalt der Dateien

| # | Thema | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- |
| N1 | `note` | Jedes verbleibende Profil erhält eine `note` mit Zweck in einem Satz (wie bei `Profiling.json`). Der Leser sieht den Zweck in der Datei und in der GUI; `docs/Profilformat.md` verweist dann nur noch knapp auf die Ordner. || Wie empfohlen. |
| N2 | `name` | Profilname gleich Dateiname ohne Endung: `CLI Coverage` → `Coverage`, `Vergleich bis 1000` → `Vergleich`, dazu P6. Der Name landet in den Laufdaten; bestehende Läufe behalten ihren Namen. || Wie empfohlen. |
| N3 | Ordner | `CLI-Debug`, `CLI-Release` und `CoreTests` behalten: Sie trennen Prüfläufe, Messläufe und Testprofile. || Wie empfohlen. |
| N4 | `addOns` | Behalten: Jede Datei schreibt alle Add-on-Felder aus, wie es die GUI beim Speichern tut. || Wie empfohlen. |

## Tests

| # | Thema | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- |
| T1 | Betroffene Tests | P8 und N2 ändern `exampleProfile` und `storedProfilesFound` in `ProfileTests.swift`. `storedProfiles` folgt den Dateien von selbst. Mitziehen. || Wie empfohlen. |
