# Paketzeiten – Prognose und Sitzungskalibrierung

Entwurf. Die Einplanung steht in den [Projektnotizen](../ProjectNotes.md).

## Prognose von Paketdauer und Restzeit

### Ziel

[VI] Prüfen, wie gut sich Paketdauer und Restzeit vorhersagen lassen.
README „Laufzeitanalyse“, Forschungslog vom 19.12.2026 und
`RunAnalysis` in Configuration als Einstieg verwenden. Der angezeigte
Fehler bewertet die Paketzeit bei tatsächlicher Paketgröße. Die Wirkung
einer anderen Größe und die Restzeit müssen separat überprüft werden.

### Vorgehen

1. [Versuch zur Kantenlage](../Experimente/PaketzeitKantenlage/README.md) auf mehrere
   aufeinanderfolgende Paketwellen ausweiten. Im Release-Build Probe und
   Test räumlich trennen, auch bei Lücken und kurzen Reststücken. Die
   Workerzahl innerhalb eines Vergleichs konstant halten. Bei SidePairs
   mit zehn Workern die Überschreitung der Zielzeit überprüfen. Den Fehler
   von Paketdauer und Restzeit getrennt ausweisen. Gleiche Suchaufträge
   mit fester Paketgröße als Kontrolle rechnen.
2. Nur bei belastbarer Prognose dynamische, zusammenhängende Pakete auf einem Experiment-Branch erproben.
   Änderungen glätten und begrenzen. Bereits vergebene Bereiche beibehalten.
   Reststücke, Abbruch, Wiederaufnahme und Prüfgrenzen absichern.
3. Workerzahl separat bei konstantem Auftrag und Paketgröße variieren.
   Einzelworker, Kernzahl und Überbelegung vergleichen. Kleinste Workerzahl
   nahe dem besten Durchsatz bevorzugen. Vorbereitung und Filterkosten
   getrennt betrachten.
4. Prüfen, ob Paketzeiten abgeschlossener Läufe die nächste Abstimmung
   bei vergleichbarer Kantenlage verbessern. [CA]

## Sitzungskalibrierung auf dem Mac prüfen [CA]

### Ziel

Für Brute Force prüfen, wie schnell die ersten Pakete bei hohen Kanten
abgeliefert werden und wann die Zielzeit von 10 bis 60 Sekunden greift.

### Voraussetzungen

README „Automatisch abstimmen“, `PackageTuning.swift` und `CalibrationSession.swift`
lesen. Im Release-Build messen. Debug separat auf Bedienbarkeit prüfen.
Die Startwerte ohne Messung sind Schätzungen. Zielzeit und Messergebnis gelten
nur bis zum Beenden der App. Die CLI kann die Grundregel reproduzieren.

### Vorgehen

1. Brute Force direkt mit gleichen Optionen für 1–10.000 und 990.001–1.000.000
   starten. Jeweils vor und nach „Jetzt messen“ die ersten Paketzeiten,
   Workerzahl und Paketgröße erfassen. Nach einigen Paketen stoppen.
2. Im selben Fenster die Zielzeit von 10 auf 60 Sekunden ändern und in
   einem zweiten Fenster die Wiederverwendung prüfen. Bei kleinen Auswahlen
   begrenzen vier Pakete je Kern den Vorschlag. Bei einer Kante je Paket
   ist keine weitere Verkleinerung möglich.
3. Euklid mit langer Vorbereitung und Gauß mit demselben Profil vergleichen.
   Bei Zeitüberschreitung der Probe prüfen, ob der letzte Messwert erhalten
   bleibt. Vorbereitung und Paketlaufzeit getrennt ausweisen.
4. Im Prüfmodus offene, verstreute Bereiche wählen. Kontrollieren, dass
   die Paketgrenzen den Bestand respektieren und die Probe keine Prüfung
   verbucht. Ergebnisse mit Hardware und Build im Forschungslog festhalten.
