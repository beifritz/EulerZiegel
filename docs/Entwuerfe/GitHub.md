# GitHub vorbereiten [VI]

Entwurf vom 25.12.2026 für M14. Die Empfehlungen sind Vorschläge [CA]. [VI] stimmt je Frage
zu oder weicht ab. Vorbereitet wird zunächst alles ohne GitHub-Account (Teil A). Teil B ruht,
bis [VI] sich für GitHub entscheidet.

**Ziel**

Das Projekt lässt sich jederzeit auf GitHub stellen, ohne dass dort noch etwas aufzuräumen
ist. Lizenz, bereinigte Historie und Doku liegen lokal fertig vor. Ob und wann veröffentlicht
wird, entscheidet [VI] später.

**Voraussetzungen**

- Arbeitsregeln für Git und Versionen: [AGENTS.md](../../AGENTS.md), Abschnitt „Git und
  Versionierung“. Pushen bleibt bei [VI].
- Einstieg in GitHub: Abschnitt „GitHub in fünf Begriffen“ unten.

**Ausgangslage** (Stand 25.12.2026, aus `git` gelesen)

| Punkt | Befund |
| --- | --- |
| Historie | 663 Commits seit 13.07.2025, eine Autoradresse; Mitautoren-Trailer von Claude und Codex mit `noreply`-Adressen |
| Remote | nur `origin` auf dem eigenen Netzlaufwerk |
| Fremdmaterial in alten Commits | 38 Dateien unter `docs/InternetSuche/` und `mixes/`, darunter 4 fremde PDFs; heute nicht mehr im Baum, aber in der Historie |
| Netzwerkangaben in alten Commits | `mixes/Git-Push-Syno*` enthalten Adressen und Befehle zum eigenen NAS |
| `misc/` | heute ignoriert (267 MB), früher mehrfach versioniert |
| Lokal und ignoriert | `Daten/` (Dev-Datenbank), `build/` (Archive), `*.sqlite`, `*.zip`, `*.log` |
| Baum heute | keine persönlichen Pfade, kein Entwicklerteam im Projekt; Bundle-IDs `de.beifritz.*` |
| Branches | `main`, `develop`, `archive/seitenpaare-zwei-listen` |
| Tags | 22, davon 17 Versionstags `v0.1.0` … `v0.37.0` und 5 `archive/…` |
| Sprache | Doku, Commits und Oberfläche Deutsch |

## Teil A – jetzt, ohne Account

| # | Frage | Empfehlung [CA] | Begründung | Entscheidung [VI] |
| --- | --- | --- | --- | --- |
| 1 | Lizenz | MIT oder BSD-3-Clause als `LICENSE` im Wurzelordner | kurz, verbreitet, erlaubt Lernen und Weiterverwenden; BSD-3 verbietet zusätzlich Werbung mit dem Namen; Lockern später möglich, solange [VI] allein Rechte hat | BSD-3-Clause |
| 2 | Historie | behalten, aber eine bereinigte Kopie mit `git filter-repo` erzeugen: ohne `docs/InternetSuche/`, `mixes/` und früheres `misc/`; das Original bleibt unverändert | der Lernweg bleibt sichtbar, Fremdmaterial und NAS-Angaben verschwinden; ein Neuanfang ohne Historie verlöre Tags und Changelog-Bezüge | |
| 3 | Autorendaten | in der Kopie die Autoradresse durch die spätere GitHub-`noreply`-Adresse ersetzen (bis Teil B ein Platzhalter); Mitautoren-Trailer bleiben | keine private Adresse öffentlich; die Herkunft der Agentenarbeit bleibt nach AGENTS.md erkennbar | |
| 4 | Bundle-IDs `de.beifritz.*` | behalten, wenn die Domain öffentlich sein darf; sonst vor der Veröffentlichung ein neutrales Präfix | eine Änderung kostet App-Einstellungen und zuletzt geöffnete Datenbanken | |
| 5 | `misc/`, `Daten/`, `build/` | bleiben lokal und ignoriert | Rohdaten, Archive und Notizen gehören nicht ins Repository; Referenzdaten später aus geprüften `main`-Ständen | |
| 6 | Sprache | Doku bleibt Deutsch; README erhält oben einen kurzen englischen Absatz (Zweck, Bauen, Lizenz) | Übersetzen der ganzen Doku lohnt erst mit Lesern; der Absatz macht das Projekt auffindbar | |
| 7 | AGENTS.md | veröffentlichen, vorher mit der übrigen Doku auf private Angaben durchsehen | zeigt die Arbeitsweise mit Agenten, ein Teil des Lernziels | |
| 8 | Branches und Tags | nur `main`, `develop` und die Versionstags; `archive/…` und Experimente bleiben lokal | Archive sind Arbeitsstände, keine Ergebnisse | |
| 9 | Releases | vorerst keine fertigen App-Dateien, nur Quellstand und Tags | ohne Notarisierung blockiert macOS heruntergeladene Apps | |
| 10 | Mitwirkung | Fragen und Hinweise willkommen, Beiträge ohne Zusage; keine eigene Beitragsanleitung | Lernprojekt mit einer Person in der Leitung | |

## Teil B – erst mit Account (ruht)

| # | Frage | Empfehlung [CA] | Begründung | Entscheidung [VI] |
| --- | --- | --- | --- | --- |
| 11 | Automatische Builds (CI) | GitHub Actions erst nach der Veröffentlichung, dann Build und Tests auf `main` | macOS-Rechenzeit ist im privaten Repository teuer, öffentlich frei | |
| 12 | Sichtbarkeit | zuerst privat, nach Durchsicht öffentlich | in Ruhe ansehen, bevor andere es sehen | |
| 13 | Remote | GitHub als zweites Remote `github`; `origin` bleibt | das Netzlaufwerk bleibt die Hauptablage | |
| 14 | Account | persönlicher kostenloser Account; Name frei, auch ein Pseudonym | private Repositories sind kostenlos | |
| 15 | Anmeldung | Zwei-Faktor-Anmeldung mit Authenticator-App; „Keep my email addresses private“ an | GitHub verlangt 2FA; die Einstellung liefert die `noreply`-Adresse für Frage 3 | |
| 16 | Zugang von diesem Mac | GitHub CLI `gh`, Anmeldung über den Browser | kein eigener SSH-Schlüssel nötig | |

## GitHub in fünf Begriffen

- **Repository:** ein Projekt mit seiner ganzen Git-Historie, wie unser Repository auf dem
  Netzlaufwerk, nur bei GitHub.
- **Remote und Push:** Ein Remote ist ein entferntes Repository; Push überträgt Commits dorthin.
  Bei uns pusht nur [VI].
- **Privat oder öffentlich:** Privat sehen nur eingeladene Personen, öffentlich alle.
- **Issue und Pull Request:** Ein Issue ist eine Frage oder ein Fehlerbericht; ein Pull
  Request schlägt Commits zur Übernahme vor, ähnlich unserem `task/…`-Merge.
- **Actions:** automatische Abläufe bei GitHub, etwa Bauen und Testen nach jedem Push.

## Vorgehen

1. [VI] entscheidet Teil A (Spalte „Entscheidung“).
2. Lokal vorbereiten, ohne Netz und ohne Account, in kleinen Commits:
   1. `LICENSE` und englischer README-Absatz (Fragen 1, 6).
   2. AGENTS.md und Doku auf private Angaben durchsehen (7).
   3. Bundle-IDs nach Entscheidung (4).
   4. Bereinigte Kopie der Historie in einem eigenen lokalen Ordner mit Prüfskript (2, 3, 8).
3. Teil B, sobald [VI] sich für GitHub entscheidet; die Schritte mit dem Account macht [VI]
   selbst, Befehle bereite ich vor.

**Prüfung**

- Jede Frage aus Teil A hat eine Entscheidung [VI].
- In der bereinigten Kopie fehlen `docs/InternetSuche/`, `mixes/` und `misc/` in allen
  Commits; die private Adresse kommt nicht vor; Build und Tests der Kopie sind grün.
- Das Original-Repository ist unverändert.

**Später andocken**

- Notarisierung und Apple-Developer-Account für fertige App-Dateien (Frage 9).
- Englische Doku und Übersetzung der App (siehe M13 und Ideen-Eingang).
