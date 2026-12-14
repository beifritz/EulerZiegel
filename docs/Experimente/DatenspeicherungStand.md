# Identität, Bereichsabdeckung und Wiederaufnahme – Stand (2026-12-14)

Zusammenfassung der Untersuchung im pausierten Branch `experiment/datenspeicherung`
(Code, Tests und SQLite-Prototyp liegen dort; Details im Changelog jenes Branches).

## Ergebnisse an kleinen Beispielen

- **Identität:** Ein primitiver Ziegel ist über seine kanonischen Kanten
  `a > b > c` mit `gcd = 1` eindeutig (`Brick`, `Brick.isPrimitive`). Jeder Batch
  trägt seinen Suchvertrag (`BrickSearchContract`: Suchweg, Optionen, globale
  Grenzen, Core-Version).
- **Bereichsabdeckung:** Abgeschlossene Bereiche werden mit ihren Grenzen
  festgehalten; Lücken ergeben sich aus diesen Grenzen, nicht aus einem festen
  Raster. Unregelmäßige Bereiche und globale Untergrenze 44 stimmen mit einem
  Gesamtlauf überein. Eine Sortierreihenfolge belegt keine Abdeckung.
- **Wiederaufnahme:** Die globale Untergrenze muss erhalten bleiben. Für `1...240`
  enthält der Bereich `200...240` den Ziegel `(240, 117, 44)`; ein eigenständiger
  Suchvertrag `200...240` schließt dessen kleinere Kanten aus.
- **Gezielte Berechnung fehlender Bereiche:** intern für alle damaligen Suchwege
  geprüft; ausgewählte Bereiche stimmen mit dem vollständigen Lauf überein. Die
  Vorbereitung (z. B. primitive Paare) bleibt global.
- **Prototyp:** Lokales SQLite-Werkzeug für einen Schreiber: primitive Ziegel,
  Bereiche, Such- und Prüfläufe mit Kennung und Git-Revision; Lücken ergänzen,
  Obergrenze erweitern, unabhängige Prüfung mit Brute Force/Direkt fortsetzbar.
  Bis 100.000: 65 primitive Ziegel, Datei 32.768 Byte.

## Entscheidung [VI]

Erster Umsetzungsschritt auf `develop`: öffentliche Bereichsauswahl im Core –
nur gewählte Bereiche größter Kanten bei fester globaler Untergrenze berechnen.
Unabhängig von der Speichertechnik; Grundlage jeder echten Fortsetzung.

Umgesetzt auf `develop`: Bereichsauswahl und Ergebnisablage (JSON, CLI `--store`),
siehe README „Ergebnisablage“.

## Offen (aus dem Experiment)

- Handhabung und Laufzeit großer Such- und Prüfbereiche.
- Dauerlauf, belastbares Schema, mögliche MariaDB-Anbindung; parallele Schreiber
  und Stromausfall nicht nachgewiesen.
- Umgang mit Tripeln und skalierten Ziegeln; verlässliche Testreferenz.
