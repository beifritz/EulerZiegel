# Profilformat

Gemeinsames JSON-Laufprofil für CLI, GUI und Tests. Einstieg: [README](../README.md#schnellstart-cli).

Profile verwenden ein gemeinsames JSON-Format ohne Versionsfeld, gegliedert in
Grundprofil (`search`: Suchweg, Optionen, kleinste Kante; bestimmt die Reihe), Lauf (`run`:
Bereiche und Ausführungsparameter) und Add-ons (`addOns`), zum Beispiel:

```json
{
  "name": "Vergleich",
  "note": "Vergleichslauf",
  "search": { "algorithm": "brute-force", "mode": "side-pairs", "options": { "parity": "on", "residues": "on" } },
  "run": { "ranges": [{ "start": 1, "end": 1000 }], "workers": 3, "rangeSize": 250 },
  "addOns": {
    "enabled": true,
    "general": { "cancellation": true, "progress": true, "signposts": false },
    "path": { "tripletCount": true, "sidePairCapacity": 0, "filterStatistics": false }
  }
}
```

Pflichtfelder: `name`, `search.algorithm`, `search.mode`, `run.ranges` (Bereiche der
größten Kante, z. B. `[{ "start": 201, "end": 300 }, { "start": 801, "end": 1000 }]`).
Das optionale `search.minEdge` (Standard 1) begrenzt die kleinste Kante und gehört zur Reihe.
Unter `run` ist `minEdge` ein unbekanntes Feld.
Eine fehlende `note` ist leer; sie lässt sich in der GUI mehrzeilig bearbeiten.
Fehlende `options` bzw. Achsen erhalten ihren Standard, fehlende `workers` und `rangeSize` 1 und 100.000.
Das optionale `run.priority` wählt die Task-Priorität: `foreground` (Vordergrund, Standard),
`alongside` (Nebenher) oder `idle` (Hintergrund). Es wird nur geschrieben, wenn es vom
Standard abweicht, und ändert den Suchvertrag nicht.
Das optionale `run.timeLimit` (Sekunden, positiv) ist das Zeitbudget der aktiven Laufzeit eines
Suchlaufs, mit `--check` auch des Prüflaufs; danach endet er wie mit Stop und lässt sich fortsetzen. Es wird nur geschrieben, wenn
es gesetzt ist, ändert den Suchvertrag nicht und steht nicht in den Laufdaten. CLI und GUI lesen
es auch als `90m`, `8h` oder `1h30m`.
Die GUI bearbeitet die Bereiche als Text wie bei `--ranges` (`1-1000,5001-6000`).
Ein fehlender Block `addOns` und fehlende Felder darin bedeuten `true`;
`sidePairCapacity` erhält 0, `filterStatistics` und `signposts` erhalten `false`.
Unbekannte Felder in einem Block, etwa Tippfehler oder Felder früherer Formate,
werden mit einer Fehlermeldung abgelehnt, die die erlaubten Felder nennt.

Welche Optionen und wegabhängigen Add-ons ein Suchweg hat, beschreibt der Core
(`EulerCore.Path.all`); die Fähigkeiten folgen aus den Protokollen der
Suchweg-Typen. `eulerziegel --capabilities -v` gibt sie aus, `*` markiert den bevorzugten
Weg je Verfahren; ohne `-v` fehlt die Zeile „Standardwerte“, mit `--tsv` entstehen Tabellen mit
Kopfzeile aus Schlüsseln:

```text
Suchweg                   primitiv  Achsen
euclid/direct             Filter    generator=mn/mn-step/berggren
euclid/side-pairs *       schnell   generator=mn/mn-step/berggren
brute-force/direct        Filter    lowerBound, parity, residues (off/on)
brute-force/side-pairs *  schnell   lowerBound, parity, residues (off/on)
gaussian/direct *         schnell   masks=half/all, factors=sieve/trial
gaussian/side-pairs       schnell   masks=half/all, factors=sieve/trial
divisor/direct *          schnell   –

Suchweg                   Add-ons des Suchwegs
euclid/direct             Tripelzahl
euclid/side-pairs *       Tripelzahl, Seitenpaar-Reservierung, Filterstatistik
brute-force/direct        Filterstatistik
brute-force/side-pairs *  Tripelzahl, Seitenpaar-Reservierung, Filterstatistik
gaussian/direct *         Tripelzahl, Filterstatistik
gaussian/side-pairs       Tripelzahl, Seitenpaar-Reservierung, Filterstatistik
divisor/direct *          –

Allgemein (alle Suchwege): Abbruch, Fortschritt, Signposts
Standard: gaussian/direct; * bevorzugter Weg ohne --mode
Standardwerte: factors=sieve, generator=mn, lowerBound=off, masks=half, parity=off, residues=off
```

Bis Core 0.18 war `lowerBound=on` Standard; Reihen und Repo-Profile mit `on` nennen den Wert ausdrücklich.

`addOns.general` gilt für alle Suchwege. Eine nicht unterstützte Option ist ein
Fehler (Suchvertrag); ein eingeschaltetes, aber nicht unterstütztes Add-on ist
wirkungslos: Das Profil bleibt gültig, CLI und GUI zeigen „wirkungslos bei …“.

- `enabled`: Hauptschalter; aus läuft jeder Suchweg nur seine Grundfunktion.
- `cancellation`: Abbruch innerhalb eines Bereichs; zwischen Bereichen und in den
  Euklid-Vorbereitungen wird stets geprüft, die GUI schaltet ihn bei
  eingeschalteten Add-ons immer ein.
- `sidePairCapacity`: reservierte Plätze je erstmals belegter gerader oder ungerader
  Partnerliste bei SidePairs. 0 (Standard) deaktiviert die Reservierung. Negative Werte
  weist der Core auch bei ausgeschalteten Add-ons zurück. Eine höhere Kapazität kann
  Laufzeit sparen und erhöht den Speicherbedarf (siehe [Messungen](Forschungslog.md)).
- `filterStatistics`: zählt die Arbeitsschritte des Suchwegs (CLI: laufend in der
  Statuszeile, am Ende als Zeile „Filter:“ mit Anteilen). Brute Force: Kandidaten,
  Paritäts- und Residuen-Ablehnungen, Quadratprüfungen und Treffer; kostet etwa das
  2-Fache der Laufzeit. Gauß: Skalierungen `k | a` (davon unbrauchbar, ohne
  Erzeuger), Masken (davon verworfen), Partner, erzeugte Gegenkatheten größer als `a`
  bzw. unter der Untergrenze, Paarprüfungen der dritten Flächendiagonale und Treffer;
  kostet etwa 10 %. Euklid und Brute Force SidePairs zählen zusätzlich Paarprüfungen
  und Treffer der Seitenpaartabelle.
  Bei Brute Force zählen alle Kandidaten ab dem Profilminimum. „Unterkante“
  zählt die vor der Paritätsprüfung übersprungenen Partner. Direkt gilt das für
  die b-Schleife und jede erreichte c-Schleife. Die Summe aus Unterkante,
  Parität, Residuen und Quadratprüfungen ergibt die Kandidatenzahl. Für eine
  ganzzahlige Diagonale muss das Quadrat der Partnerkante größer als das Doppelte
  der größten Kante sein. Eine höhere Vorgabe durch `minEdge` bleibt wirksam.
  Die laufende CLI-Zeile zeigt Kandidaten oder Paarprüfungen mit den jeweiligen Treffern.
  Bei Brute Force SidePairs bezeichnet „Treffer“ ganzzahlige Flächendiagonalen,
  „Ziegel“ die gemeldeten primitiven Ziegel. Bei Euklid SidePairs zählt die
  Primitivgruppe übersprungene Skalierungen. Die Anzeige folgt den Zählergruppen
  des gestarteten Suchwegs (`EulerCore.Path.filterGroups`).
  Die Abschlusszeile weist zusätzlich übersprungene Kanten und Paare,
  durch Paritätsaufteilung gesparte Prüfungen und wegen ggT > 1 verworfene Treffer aus,
  sofern solche Einsparungen oder Ablehnungen auftreten.
- `signposts`: markiert Vorbereitung und Bereiche als Intervalle
  (`de.beifritz.EulerZiegel`, Kategorie „Points of Interest“) für die gleichnamige
  Spur im Time-Profiler-Template.

Die CLI-Optionen `--add-ons`, `--cancellation`, `--progress`, `--signposts`,
`--triplet-count`, `--filter-stats` (je `on|off`) und `--side-pair-capacity <zahl>`
überschreiben die Profilwerte; `--help` zeigt sie nach Suchweg, Lauf und Add-ons
gruppiert und beginnt mit der Versionszeile. `--version` gibt nur diese aus:
Anwendung und Core haben eigene Versionen und Buildnummern, gefolgt vom gemeinsamen
Git-Stand und der Build-Konfiguration, z. B.
`eulerziegel 0.43.0 (61), Core 0.22.0 (28), v0.43.0-37-g9f71e45476ba, Release`.
GUI und CLI verwenden dieselbe Anwendungsversion. In `runs.core_version` steht
die Version des tatsächlich geladenen Frameworks einschließlich Core-Build.
Der Core prüft Grenzen und erlaubte
Kombinationen; die Profilschicht prüft zusätzlich Format und Namen.

Alle hinterlegten Profile sind auf dieses Format umgestellt. Es gibt keine
Versionsprüfung oder automatische Übersetzung früherer Profilformate.
Jedes Profil unter `Profiles/` nennt seinen Zweck in `note`; der Name entspricht dem Dateinamen.
`CLI-Debug` enthält Prüfläufe, `CLI-Release` Messläufe und `CoreTests` Testprofile.
`CLI-Release/Profiling.json` ist das Startargument der Aktion „Profile“
beider CLI-Schemes: Euklid SidePairs bis 100.000.000 mit 4 Workern, 20 Paketen und Signposts
(Points of Interest `prepare` und `range`), etwa 17 s. Die Skriptphase „Instruments-Profil“ des CLI-Targets kopiert das Profil neben die ausführbare Datei.
Die CLI löst das Scheme-Argument `--profile @executable_path/Profiling.json` dort auf.
Damit hängt die Aktion weder vom Arbeitsverzeichnis noch von der Makroexpansion im Scheme ab.
Bleiben die Points of Interest auf einem
Standardkonto ohne Admin-Rechte leer („log archive is corrupt or incomplete“), braucht das Konto
Leserechte (ACL mit Vererbung) auf `/private/var/db/diagnostics`. Laufzeiten nur mit Release-Builds vergleichen; die Profile unter
`CLI-Debug` dienen der Prüfung, nicht der Messung.
Optionale Felder dürfen fehlen; beim Speichern werden ihre Defaults ausgegeben.
`Sources/Configuration` enthält Dateiformat und Dateiverwaltung, `Sources/Storage` die
Ergebnisablage. Beide nutzen den Core unabhängig voneinander, werden von CLI, GUI und
Tests geteilt und gehören nicht zum Core-Framework.
