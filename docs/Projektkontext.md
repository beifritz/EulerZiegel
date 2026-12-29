# EulerZiegel – Kontext für neue Chats und Agenten

Diese Übergabe fasst die Gründe hinter den Entwurfsentscheidungen aus dem
Projektgespräch bis zum 19.12.2026 zusammen. Sie ist kein Chatarchiv. Für
den aktuellen Auftrag gilt der erste offene [Meilenstein](ProjectNotes.md#meilensteine), für die
Arbeitsweise [AGENTS.md](../AGENTS.md). Den tatsächlich ausgelieferten Stand
zeigen [Changelog](../CHANGELOG.md) und Git. Ein Versuch unter
`docs/Experimente/` kann auf `develop` liegen, ohne Teil der App zu sein.

## Wie [VI] das Projekt nutzt

EulerZiegel ist ein Lern- und Forschungsprojekt. [VI] möchte verstehen,
warum etwas funktioniert. Ein konkretes Zahlenbeispiel oder ein kleiner
Vergleichslauf ist dafür oft hilfreicher als eine große Abstraktion.
Er probiert die GUI selbst aus, auch in Debug und mit ungewöhnlichen
Kombinationen wie einem Paket für zehn Worker oder 42 Workern auf zehn
Kernen. Solche Fälle zeigen, wo Anzeige und tatsächliche Arbeit auseinanderfallen.

Der [Architekturcheck](Experimente/WorkerzeitAblage/Architekturcheck.md) beschreibt die Zuständigkeiten
für Laufsteuerung und Ablage vor der Integration der Workerzeit.
Für strukturelle Änderungen gilt die Abstimmung aus
AGENTS.md. Eine Nebenfrage oder eine Idee im Gespräch ist noch kein Bauauftrag.

## Was als Ergebnis zählt

Verschiedene Suchwege sollen für denselben Suchvertrag dieselben primitiven
Euler-Ziegel liefern. Paketgrößen und Workerzahlen dürfen das Ergebnis nicht
verändern. Auch ein vollständig durchsuchter Bereich **ohne Treffer** ist
wertvoll. Aus der Ziegelliste allein lässt sich keine Abdeckung ableiten.

Der Scan zerlegt die ausgewählten a-Kanten in zusammenhängende Pakete.
Bei einem gespeicherten Scan bestimmt die gesicherte Abdeckung die Lücken.
Seit M4 beginnen die Paketraster von Scan und Prüfung bei Kante 1.
Die Prüfung vergleicht jedes eigene Prüfpaket mit dem Bestand. Bereits
bestandene Kanten können beim Fortsetzen ein Randpaket verkürzen.

Ein erneuter Lauf mit demselben Verfahren prüft die Reproduzierbarkeit.
Ein unabhängig implementierter Suchweg kann zusätzlich Fehler aufdecken,
die bei jeder Wiederholung desselben Verfahrens unbemerkt bleiben.

Der Prüfeditor zeigt Paketnummern. Der Prüfplan berücksichtigt die offenen
Kanten des gewählten Prüfers. Beim Einsammeln verstreuter Reste bedeutet
„zusammenfassen“ zunächst eine gemeinsame Auswahl. Historische Grenzen und
Prüfergebnisse dürfen dabei nicht verloren gehen.

## Warum das Cockpit möglichst wenig rechnen soll

Bei Euklid SidePairs beobachtete [VI] für denselben Auftrag rund 9,5 s
ohne und 43 s mit Fortschritt. Das war der Anlass, Rückmeldungen zu begrenzen.
Diese historischen Zahlen beschreiben den damaligen Fehler. Aktuelle Messungen
stehen im [Forschungslog](Forschungslog.md).

Arbeit lokal zählen, Zwischenstände sparsam veröffentlichen, beim Lesen
auswerten. Keine Uhrabfrage pro Kandidat. Der Abbruchtakt und der Meldetakt
haben verschiedene Aufgaben. Eine gemeinsame starre Schranke ließ kleine
Pakete lange bei 0 % stehen. Bei Brute Force kann sogar eine einzelne
a-Kante lange dauern. Deshalb nutzt die Anzeige dort auch die b-Position.
Der Fortschrittsanteil beschreibt Arbeitsschritte und ist keine Zeitgarantie.

Ein Paket kann mit der Rechnung fertig sein und noch auf die Übernahme warten.
Darum unterscheiden wir „in Arbeit“, „fertig“ und „übernommen“. Ein Balken
bei 100 % ist keine SQLite-Bestätigung. Auch ein laufender Phasenindikator
während langer Vorbereitung sagt nichts über die Restzeit aus.

## Warum die Arbeitsverteilung noch Forschungsgegenstand ist

Im früheren Projekt verteilte [VI] die a-Kanten zyklisch mit der Workerzahl
als Schrittweite. So bekam jeder Worker kleine und große Kanten. Für die
heutige Wiederaufnahme sind zusammenhängende Intervalle einfacher. Die Idee
bleibt als Ziel erhalten, ungefähr gleiche **Arbeit** zu verteilen.

Bei Brute Force wächst der Aufwand häufig mit a. Die Summe der a-Werte eines
Intervalls war bei langen Paketen an bekannten Startpunkten ein guter
Anhaltspunkt. Bei kurzen Paketen oder anderen Suchwegen kann der Zusammenhang
anders aussehen. Die [Messung zur Kantenlage](Experimente/PaketzeitKantenlage/README.md)
belegt keine allgemeingültige Formel. Insbesondere können kleinere Pakete
bei Euklid wiederholtes Durchlaufen vorbereiteter Daten verursachen.

Die Laufzeitanalyse beobachtet den laufenden Auftrag und ändert keine
vergebenen Pakete. Kalibrierung, Zielzeit je Paket und Paketgrößen-Vorschlag
wurden am 23.12.2026 entfernt: Dem Suchlauf ist die Paketgröße weitgehend egal,
der Aufwand diente vor allem der Anzeige. Durchsatz je Worker verwendet die Summe der Paketzeiten,
Gesamtdurchsatz die verstrichene Suchzeit. Der Prognosefehler wurde mit der
Kalibrierung überflüssig und am 23.12.2026 entfernt; Kanten/s dient als
Drehzahlmesser.

Die Erinnerung an gute Ergebnisse mit etwa 40 Tasks im früheren mn-array-
Versuch ist ein Messanlass, keine Vorgabe für die Workerzahl. Für lange
Nebenherläufe zählt auch, ob Xcode flüssig bleibt. Workerzahl und Priorität
deshalb getrennt untersuchen. Die Betriebssystemplanung entscheidet, welche
Kerne tatsächlich rechnen.

## Workerzeit und die Analogie zur Blockverwaltung

Die Ausgangsfrage von [VI] war, wann endlich Daten ankommen. „Workerzeit“ meint
hier den gewünschten Liefertakt. Im [ersten Versuch](Experimente/Workerzeit/README.md)
signalisiert ein externer Taktgeber den Lieferwunsch. Jeder Worker merkt sich
die Generation selbst und beendet zuerst seine aktuelle a-Kante. Eine teure
Einzelkante kann den Takt überschreiten. Bei Euklid belegt eine teilweise
durchlaufene Paarliste keinen fertigen a-Bereich.

Die Analogie zum Schreibcache eines Blockgeräts trennt drei Entscheidungen.

| Entscheidung | Zweck |
|---|---|
| Paketgröße | Wie viel zusammenhängende Arbeit wird vergeben? |
| Liefertakt | Wann erhält die Anzeige neue vollständige Teilstücke? |
| Speicherintervall | Wann werden Ergebnisse dauerhaft bestätigt? |

Der [Versuch mit GUI-Modell und SQLite](Experimente/WorkerzeitAblage/README.md)
zeigte den Zielkonflikt. Frühe Lieferungen können die Anzeige verbessern,
aber viele kleine Datenbankbereiche erzeugen. Das Bündeln benachbarter
Teile vor dem Schreiben senkte in der Simulation die Zahl der Bereiche.
Bei einem Absturz wäre dafür mehr Arbeit neu zu rechnen. Nur erfolgreich
gespeicherte Bereiche dürfen bei der Wiederaufnahme übersprungen werden.
Ein echter zeitgesteuerter Schreibpuffer ist damit noch nicht produktiv.

## Warum „Dimensionen“ auf der Wunschliste steht

[VI] möchte anderen Menschen zeigen können, wie groß ein Fund wäre.
Eine frei gewählte physische Einheit macht aus abstrakten Kantenlängen
einen anschaulichen Quader. Einzelziegel und Gesamtvolumen erzählen dabei
unterschiedliche Geschichten. Der [Entwurf „Dimensionen“](Entwuerfe/Dimensionen.md)
beschreibt Vergleichsobjekte und Meilensteine. Diese Darstellung gehört an
die Ergebnisübernahme und soll die mathematische Suche nicht belasten.

## Warum die CLI unter `Contents/Helpers` liegt

App und CLI sollen heißen wie das Projekt: `EulerZiegel.app` und `eulerziegel`. Im
Programmordner `Contents/MacOS/` ginge das nicht, weil macOS Groß- und Kleinschreibung im
Dateisystem standardmäßig nicht unterscheidet. Apple sieht für Hilfsprogramme neben
`Contents/MacOS/` auch `Contents/Helpers/` vor; dort liegt die CLI. Ein Download enthält
weiter GUI, CLI und Core, und „Befehlszeile einrichten…“ verlinkt die CLI aus dem Paket.
Modulname, Targets, Schemes und Bundle-ID behalten `EulerZiegelApp`, damit Tests und
gespeicherte Einstellungen gültig bleiben ([Experiment](Experimente/AppName/README.md)).
