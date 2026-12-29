# Prinzipien

Gängige Prinzipien für Code und App-Design, auch die hier ungenutzten, und wie EulerZiegel sie
einsetzt. Die verbindlichen Regeln stehen in [AGENTS.md](../AGENTS.md); diese Datei ordnet sie
ein und begründet sie.

Prinzipien sind wie Mauerverbände: Es gibt viele, jeder hat seinen Einsatz, manche sind
Standard, manche Exoten, und manche sehen gut aus, bergen aber ein verborgenes Risiko. Der
Kartonaverband ist so einer – zwei Schalen mit Luftschicht, gut gedämmt, aber selten gebunden,
und im Hohlraum kann es brennen. (Hier spricht kurz der Maurer; danach wieder Software.)

Die Prinzipien wachsen mit der Erfahrung. Erweist sich eine Regel als falsch, wird sie geändert,
nicht verteidigt; jeder geänderte Grundsatz erhält eine Zeile im [Changelog](../CHANGELOG.md).

**Spalten**

- **Einsatz:** wann das Prinzip hier greift.
- **Grund:** warum.
- **Stufe:** Standard (immer), Exot (selten, mit Anlass), verboten (verstecktes Risiko).
- **Anker:** Abschnitt in AGENTS.md, sonst „–“.
- **Vorliebe [VI]:** aus Entscheidungen und Sichtungen erkennbar; „[CA]“, wo nur geschätzt.

## Entwurf und Abstraktion

| Prinzip | Einsatz | Grund | Stufe | Anker | Vorliebe [VI] |
| --- | --- | --- | --- | --- | --- |
| KISS – einfach halten | überall | einfacher Code, der das Richtige tut, schlägt eleganten, der das Falsche abstrahiert | Standard | Entwurfsprinzipien | stark |
| YAGNI – nicht auf Vorrat bauen | neue Protokolle, Wrapper, Schichten | nur mit nachgewiesenem Nutzen im vorliegenden Code | Standard | Entwurfsprinzipien („Abstraktion nur mit konkretem Anlass“) | stark |
| DRY – nichts doppelt | Wissen und Regeln, nicht jede ähnliche Zeile | eine Quelle je Tatsache, z. B. Optionstabelle für Hilfe, Manpage und Vervollständigung | Standard | Anweisungen in Markdown („an einer Stelle pflegen“) | ja |
| Dreierregel | Zentralisieren im Produktivcode | erst bei echtem Mehrfachgebrauch ab drei Stellen bündeln; zwei ähnliche Stellen sind oft Zufall | Standard | – | ja, ausdrücklich |
| Kleine Skripte zweckmäßig | Auswertungen unter `docs/Experimente/` | ein Skript darf alles selbst tun; Bibliotheken lohnen erst bei Wiederverwendung | Standard | – | ja, ausdrücklich |
| Protokollorientierung | Core intern: Suchwege, Paarquellen, Hooks, Add-ons | Fähigkeiten folgen aus Konformitäten, nicht aus Hand-Tabellen | Standard | Projekt (Architektur) | stark |
| Generics statt Existentials | Hotpath, innere Schleifen | außen einmal wählen (`…Work`-Muster), innen konkrete Typen; kein `any` | Standard | Projekt (Architektur) | stark |
| Daten an der Grenze | öffentliche Core-API, Profil | Protokolle bleiben intern, nach außen gehen Werte | Standard | Projekt (Architektur) | stark |
| Komposition statt Vererbung | Typentwurf | Swift-Werttypen und Protokolle; Klassenhierarchien binden zu fest | Standard | – | [CA] ja |
| SRP – eine Verantwortung | Typen und Dateien | ein Grund zur Änderung; z. B. `SearchDispatcher` wählt, `RangeExecutor` führt aus | Standard | Projekt | ja |
| OCP – offen für Erweiterung | neue Suchwege | neuer Typ plus Eintrag in `SearchPaths.all`, ohne CLI/GUI zu ändern | Standard | Projekt (Architektur) | ja |
| LSP – Ersetzbarkeit | Suchwege | alle Suchwege liefern für denselben Vertrag dieselben Ziegel | Standard | Projekt | stark (Korrektheit) |
| ISP – schmale Schnittstellen | Fähigkeitsprotokolle | ein Suchweg erfüllt nur, was er kann | Standard | Projekt (Architektur) | ja |
| DIP – gegen Abstraktionen | Ablage | erst mit einer zweiten Ablage (etwa MariaDB) ein Protokoll; bis dahin `SQLiteStore` direkt | Exot | Projekt | nur an der Ablage |
| Gesetz von Demeter | Ansichtsmodelle | nicht durch fremde Objekte greifen | Exot | – | [CA] neutral |
| Dependency Injection per Container | – | bei dieser Größe Umweg; Übergabe per Initialisierer genügt | verboten | – | [CA] nein |

## Struktur und Sprache

| Prinzip | Einsatz | Grund | Stufe | Anker | Vorliebe [VI] |
| --- | --- | --- | --- | --- | --- |
| Struktur folgt Fachlichkeit | Ordner, Dateien, Typnamen | das fachliche Konzept erkennen, nicht den Implementierungsweg | Standard | Entwurfsprinzipien | stark |
| Gemeinsame Sprache (Glossar) | Chat, Code, Oberfläche, Doku | dieselben Wörter überall; Abweichungen werden angesprochen | Standard | Begriffe und Glossar | stark |
| Bereiche mit klaren Grenzen | Core, Configuration, Storage, GUI, CLI, Profiles | Core unabhängig von CLI/GUI; Configuration und Storage unabhängig voneinander | Standard | Projektordnung, Projekt | stark |
| Hohe Kohäsion, lose Kopplung | Bereichsgrenzen | Änderungen bleiben in einem Bereich | Standard | Projektordnung | ja |
| Vollständiger `switch` statt Wörterbuch | Aufzählungen über Fälle | der Compiler meldet vergessene Fälle | Standard | Projekt (Architektur) | stark |
| Rollen trennen: Modell, Ansichtsmodell, Ansicht (MVVM) | GUI | Ansicht zeigt nur und reicht Klicks weiter; Ansichtsmodell hält Zustand und Aktionen und ist ohne Oberfläche testbar (z. B. `StoreViewModel.openEdges`); Modell kennt keine Oberfläche | Standard | Projekt (Core unabhängig) | ja |
| Ordner nach Technik (`Models/`, `Views/`, `Controllers/`) | – | Rollen ja, Ordner nein: `Scan/`, `Check/`, `Store/` halten Ansicht und Ansichtsmodell zusammen, sonst widerspricht es „Struktur folgt Fachlichkeit“ | verboten | Entwurfsprinzipien | nein |

## Korrektheit und Daten

| Prinzip | Einsatz | Grund | Stufe | Anker | Vorliebe [VI] |
| --- | --- | --- | --- | --- | --- |
| Korrektheit vor Optimierung und Struktur | immer | Forschungsprojekt: nachvollziehbare Ergebnisse zuerst | Standard | Projekt | stark |
| Unabhängige Referenz | Prüfläufe | Brute Force ohne Vorfilter prüft die schnellen Verfahren | Standard | Projekt | stark |
| Früh scheitern | Eingaben, Profile, Ablage beim Öffnen | Fehler an der Quelle melden statt still weiterrechnen | Standard | – | ja |
| Einzige Quelle der Wahrheit | Datenbank, Optionstabelle, Glossar | keine Abschriften, die auseinanderlaufen | Standard | Anweisungen in Markdown | ja |
| Werttypen und Unveränderlichkeit | Konfiguration, Ziegel, Laufdaten | unveränderliche Abbilder sind sicher über Threads | Standard | – | [CA] ja |
| Ungültige Zustände nicht darstellbar | Typen wie `Brick` | ein Ziegel entsteht nur mit gültigen Kanten | Standard | – | [CA] ja |
| Erzwungenes Auspacken (`!`) | – | stürzt ab statt zu melden | verboten | – | nein |

## Performance

| Prinzip | Einsatz | Grund | Stufe | Anker | Vorliebe [VI] |
| --- | --- | --- | --- | --- | --- |
| Erst messen, dann optimieren | Suchwege | nur optimierte Builds mit reproduzierbaren Eingaben zählen | Standard | Projekt | stark |
| Laufzeitwächter | Performance-Tests | Rückschritte sofort sehen | Standard | – | ja |
| Ausführungsparameter getrennt vom Vertrag | Worker, Paketgröße, Priorität | Laufzeitvergleiche ändern die Ergebnisse nicht | Standard | Projekt (Architektur) | ja |
| Vorzeitige Optimierung | – | verdeckt Korrektheit und kostet Lesbarkeit | verboten | Projekt | nein |

## Nebenläufigkeit

| Prinzip | Einsatz | Grund | Stufe | Anker | Vorliebe [VI] |
| --- | --- | --- | --- | --- | --- |
| Strukturierte Nebenläufigkeit (async/await) | Läufe, Ablage, GUI | Abbruch und Lebensdauer folgen der Aufgabe | Standard | – | ja |
| Kooperativer Abbruch | Stop, Ctrl-C, Zeitbudget | Empfangenes bleibt gültig und wird gesichert | Standard | – | ja |
| Feste Anzeigetakte | GUI-Laufanzeige (`DisplayCadence`) | gebündelt neu zeichnen, Haupt-Thread entlasten | Standard | – | ja |
| Combine | – | async/await deckt dasselbe ab | verboten | – | nein |

## Tests

| Prinzip | Einsatz | Grund | Stufe | Anker | Vorliebe [VI] |
| --- | --- | --- | --- | --- | --- |
| Verhalten testen, nicht Umsetzung | Unit-Tests | Umbauten ohne Testbruch möglich | Standard | Testpflege | ja |
| Fachliche Aussage erhalten | Entfernen von Tests | vorher klären, wo die Aussage weiterlebt | Standard | Testpflege | ja |
| Testcode nur im Testtarget | `Sources/` | kein produktiver Umweg nur für Tests („Zombie-Tests“) | Standard | Testpflege | stark |
| Testsuite vor Meilenstein durchsehen | Abschluss | überholte Annahmen und Doppelungen entfernen | Standard | Testpflege | ja |

## Arbeitsweise

| Prinzip | Einsatz | Grund | Stufe | Anker | Vorliebe [VI] |
| --- | --- | --- | --- | --- | --- |
| Kleine, prüfbare Schritte | jede Aufgabe | [VI] schaut über die Schulter; Diffs bleiben lesbar | Standard | Arbeitsweise | stark |
| Pfadfinderregel (Aufräumen gehört zur Aufgabe) | nach Umbau oder Erkenntnis | Bereich so hinterlassen, wie man ihn vorfinden möchte | Standard | Entwurfsprinzipien | stark |
| Vorhandene Werkzeuge zuerst | Auswertungen, Exporte, Anschauungen | erst außerhalb der App erproben (TablePro, Python, Numbers, GeoGebra) | Standard | Entwurfsprinzipien | stark |
| Experimente auf Zweigen | Nebenpfade | `experiment/…` mit eigener Doku, Übernahme nur geprüft | Standard | Git und Versionierung | ja |
| Entscheidung dort festhalten, wo sie wirkt | Regeln, Projektnotizen | überholte Varianten entfernen, Changelog als Verlauf | Standard | Anweisungen in Markdown | ja |
| Eigenmächtige Umbauten | – | Struktur nur nach Abstimmung | verboten | Arbeitsweise | nein |

## App-Design

| Prinzip | Einsatz | Grund | Stufe | Anker | Vorliebe [VI] |
| --- | --- | --- | --- | --- | --- |
| Plattformkonform (HIG) | Menüs, Kurzbefehle, Dialoge | Mac-Nutzer finden Bekanntes, z. B. Menü „Ablage“ und Menüknopf im Fuß | Standard | – | ja |
| Schrittweise Offenlegung | Karte „Erweitert“, „Details“, Balken je Worker | Wichtiges oben, Seltenes eingeklappt | Standard | – | ja |
| Ein Weg, höchstens zwei | Befehle | Menü plus Ort im Fenster; mehr Wege verwirren (Befundliste M20) | Standard | – | ja |
| Rückmeldung | Läufe | Zustand, Fortschritt, Restzeit, Gesichertes sichtbar | Standard | – | ja |
| Rahmen vom Entwurf, Maße von der Sprache | Layout | Mindest- und Höchstmaße, Anordnung und Fenster legt der Entwurf fest, Inhalte messen sich am Text; feste Breiten nur für Flächen ohne Text | Standard | – | ja |
| Starrheit und Dynamik | feste Zahlen | wenige feste Zahlen, nur wo wir festlegen, was das System nicht selbst entscheidet (Mindestfenster, Seitenleiste, Bereichshöhen, Bedienzahlen wie Seitengröße); jede einmal am Ort ihrer Wirkung mit Grund; erst streichen, dann benennen | Standard | – | stark |
| Im kleinen Fenster prüfen | GUI-Änderungen | [VI] arbeitet bei etwa 960 × 620 | Standard | – | ja |
| Lokalisierbar von Anfang an | Oberflächentexte | String Catalog, glossartreu | Standard | Kernregeln für Code | ja |
| Unix-Werkzeug | CLI | Exitcodes, stderr für Fortschritt, `-q`/`-v`, `--tsv` für Skripte, Manpage | Standard | – | ja |
| Sammeltypen für Maße oder Konstanten | – | bündeln ohne fachlichen Zusammenhang; versteckt die Grenze zwischen Starrheit und Dynamik | verboten | – | nein |
| Automatik ohne Schalter | Anzeigen | Verhalten, das sich selbst umschaltet, irritiert (Balken je Worker jetzt als Schalter) | Exot | – | eher nein |
