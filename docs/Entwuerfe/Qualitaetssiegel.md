# Storage: Qualitätssiegel und Testreferenz [VI]

Entwurf aus M17, Schritt 5. Die Fragen mit Empfehlung sind Vorschläge [CA]; [VI] entscheidet.
Die Einplanung steht im [Backlog](../ProjectNotes.md#backlog).

**Ziel**

Für jede größte Kante `a` einer Reihe soll ablesbar sein, wie gut ihr Ergebnis gesichert ist,
auch für Kanten ohne Fund. Aus den am besten gesicherten Bereichen entsteht eine
Testreferenz, gegen die Tests und neue Suchwege laufen, statt einzelner Kontrollwerte
im Glossar und in den Tests.

**Voraussetzungen**

- Prüfstand und Vollständigkeitskarte: `SQLiteStore.series()` und `coverageMap(series:)` werten
  `ranges` und `checks` mit `sweep` und `state(of:own:)` aus. Heute gelten die Stufen Lücke,
  ungeprüft, nur selbst, unabhängig und abweichend. Unabhängig heißt dabei nur: anderer Suchweg
  oder andere Optionen als die Reihe.
- `checks` hält je Prüfpaket Grenzen, Ergebnis, `stored`, `missing`, `extra` und über `runs`
  den Prüfweg mit Optionen. `ranges` vereinigt angrenzende Bereiche eines Laufs (`insertJoined`).
- Brute Force direkt mit `lowerBound`, `parity` und `residues` auf `off` (die Vorgaben) ist die
  unabhängige Referenz laut Glossar.

**Umfang**

Siegelstufen je Kante, aufsteigend; eine Abweichung überdeckt alle Stufen:

| Stufe | Bedeutung | Quelle |
|---|---|---|
| 0 Lücke | nicht gesucht | `ranges` |
| 1 Gefunden | gesucht, ungeprüft | `ranges` |
| 2 Selbst bestätigt | Prüfung mit Suchweg und Optionen der Reihe | `checks` |
| 3 Unabhängig bestätigt | Prüfung mit anderem Suchweg oder anderen Optionen | `checks` |
| 4 Referenz | Prüfung mit Brute Force direkt ohne Filter | `checks` |
| 5 Extern abgeglichen | Abgleich mit einer veröffentlichten Liste, Quelle und Stand je Abgleich | neu |
| Abweichend | letzte Prüfung einer Prüfgruppe weicht ab | `checks` |

- Stufen 0–4 sind ohne Schemaänderung aus dem Bestand ableitbar; nur Stufe 5 und die
  Prüfsumme brauchen neue Spalten oder Tabellen.
- Die Vollständigkeitskarte und die Spalten der Reihentabelle zeigen die Stufen; CLI
  `--series` nennt sie in Kanten.
- Core bleibt unverändert, außer Frage 1 wird anders entschieden.

**Fragen und Empfehlungen [CA]**

1. *Woran erkennt Storage die Referenz?* Der Suchweg-Name darf laut AGENTS.md nicht in
   Storage stehen. Möglichkeiten: (a) Core-Fähigkeit `ReferencePath` an Brute Force direkt mit
   „alle Filter aus“ als Bedingung, öffentlich als `EulerCore.Path.isReference(options:)`;
   (b) Tabelle in Configuration. Empfehlung: (a), weil Suchweg-Wissen in den Suchweg-Typ gehört.
   Folge: Core-Minor, sichtbar mit der nächsten fachlichen Core-Änderung bündeln.
2. *Ist eine Referenzprüfung einer Brute-Force-direkt-Reihe Stufe 4?* Die Reihe prüft sich
   dann selbst. Empfehlung: nein, Stufe 2. Referenz verlangt einen anderen Weg als die Reihe,
   sonst teilen sich Fehler.
3. *Ab welcher Kante lohnt die Referenz?* Brute Force direkt prüft je `a` alle Paare (b, c);
   die Laufzeit wächst etwa mit a³. Empfehlung: vor der Umsetzung die Grenze messen, bei der
   eine Prüfung eine Nacht dauert, und die Referenz nur bis dahin anstreben. Darüber bleibt
   Stufe 3 die höchste erreichbare eigene Stufe.
4. *Welche externen Listen?* Veröffentlichte Euler-Ziegel-Listen, etwa OEIS-Folgen mit
   b-Dateien; Folge, Umfang (primitiv oder alle) und Ordnung bei der Umsetzung prüfen.
   Empfehlung: eigene Tabelle `external_checks` (Reihe, Grenzen, Quelle, Stand, Anzahl,
   Ergebnis) und Abgleich per CLI aus einer lokalen Datei, kein Netzabruf im Programm.
5. *Prüfsumme je Bereich?* Anzahl und Hash der Ziegel eines Bereichs in `ranges` erkennen
   Verlust und erlauben einen schnellen Abgleich zweier Reihen ohne Ziegelvergleich.
   Empfehlung: ordnungsunabhängiger Hash (Summe eines 64-Bit-Mischwerts je Ziegel mod 2⁶⁴),
   damit `insertJoined` Anzahl und Hash beim Vereinigen einfach addiert. Schemaänderung mit
   Migration, die die Werte aus `findings` nachrechnet.
6. *Form der Testreferenz?* Empfehlung: Datei im Testtarget mit Bereich, Suchvertrag, Stufe
   und den primitiven Ziegeln, erzeugt per CLI aus Bereichen ab Stufe 3; Tests vergleichen
   Anzahl und Prüfsumme. Die Kontrollwerte im Glossar verweisen dann auf diese Datei.
7. *Wie Stufen speichern?* Empfehlung: nicht speichern, sondern wie heute aus `checks`
   ableiten, damit kein zweiter Stand entsteht.

**Vorgehen**

1. [VI] entscheidet die Fragen.
2. Stufe 4 in `state(of:own:)` und der Vollständigkeitskarte ergänzen, mit Test.
3. Prüfsumme in `ranges` mit Migration und Test (Frage 5).
4. Externer Abgleich per CLI (Frage 4).
5. Testreferenz erzeugen und in die Tests einbinden (Frage 6).

**Prüfung**

- Eine Reihe mit Selbst-, Fremd- und Referenzprüfung zeigt die drei Stufen in Karte und Tabelle.
- Ein absichtlich gelöschter Fund fällt über die Prüfsumme auf.
- Die Testsuite nutzt die Testreferenz; die bisherigen Kontrollwerte stimmen mit ihr überein.
