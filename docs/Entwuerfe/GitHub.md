# GitHub vorbereiten [VI]

Entwurf vom 25.12.2026 für M14; Teil A ist mit Version 0.37.1 umgesetzt. Die Empfehlungen sind Vorschläge [CA]. [VI] stimmt je Frage
zu oder weicht ab. Vorbereitet wird zunächst alles ohne GitHub-Account (Teil A). Teil B hat
[VI] am 29.12.2026 entschieden und mit 0.53.4 umgesetzt (`github.com/beifritz/EulerZiegel`, öffentlich).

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
| 1 | Lizenz | MIT oder BSD-3-Clause als `LICENSE` im Wurzelordner | kurz, verbreitet, erlaubt Lernen und Weiterverwenden; BSD-3 verbietet zusätzlich Werbung mit dem Namen; Lockern später möglich, solange [VI] allein Rechte hat | BSD-3-Clause, `Copyright (c) 2025–2026 Fritz (beifritz.de)` |
| 2 | Historie | behalten, aber eine bereinigte Kopie mit `git filter-repo` erzeugen: ohne `docs/InternetSuche/`, `mixes/`, früheres `misc/` und `Profiles/Misc/`; das Original bleibt unverändert | der Lernweg bleibt sichtbar, Fremdmaterial und NAS-Angaben verschwinden; ein Neuanfang ohne Historie verlöre Tags und Changelog-Bezüge. `filter-repo` vergibt allen Commits neue Kennungen; deshalb wird die bereinigte Kopie einmalig zum Arbeitsrepository (auch auf dem NAS), das bisherige bleibt als schreibgeschütztes Archiv. Danach gehen nur neue Commits normal nach GitHub | ja, mit einmaligem Umzug auf die bereinigte Kopie |
| 2a | Doku-Ordner `docs/Entwuerfe/` und `docs/Experimente/` | veröffentlichen | Entwürfe, Messungen und Auswertungen sind der Kern eines Forschungsprojekts; Forschungslog und Changelog verweisen darauf; nur für uns Gedachtes liegt schon im ignorierten `misc/` | wie empfohlen |
| 3 | Autorendaten | in der Kopie die Autoradresse durch die spätere GitHub-`noreply`-Adresse ersetzen (bis Teil B ein Platzhalter); Mitautoren-Trailer bleiben | keine private Adresse öffentlich; die Herkunft der Agentenarbeit bleibt nach AGENTS.md erkennbar | eigene Projektadresse `eulerziegel@` unter der eigenen Domain statt `noreply`, nur für dieses Projekt; gilt per `.mailmap` für Commits und Tags der Kopie und danach als `user.email` im neuen Arbeitsrepository |
| 4 | Bundle-IDs `de.beifritz.*` | behalten, wenn die Domain öffentlich sein darf; sonst vor der Veröffentlichung ein neutrales Präfix | eine Änderung kostet App-Einstellungen und zuletzt geöffnete Datenbanken | behalten; die Domain wird mit Frage 3 ohnehin öffentlich |
| 5 | `misc/`, `Daten/`, `build/`, `Profiles/` | `misc/`, `Daten/`, `build/` bleiben lokal und ignoriert; `Profiles/` wird veröffentlicht, ohne die lokalen Spielprofile (jetzt `misc/Profiles/`) | Rohdaten, Archive und Notizen gehören nicht ins Repository; Referenzdaten später aus geprüften `main`-Ständen; die Profile enthalten keine Pfade, README und Tests brauchen sie | ja |
| 6 | Sprache | Doku bleibt Deutsch; README erhält oben einen kurzen englischen Absatz (Zweck, Bauen, Lizenz) | Übersetzen der ganzen Doku lohnt erst mit Lesern; der Absatz macht das Projekt auffindbar | ja |
| 7 | AGENTS.md | veröffentlichen, vorher mit der übrigen Doku einschließlich `docs/Entwuerfe/` und `docs/Experimente/` auf private Angaben durchsehen | zeigt die Arbeitsweise mit Agenten, ein Teil des Lernziels | ja; die Kürzel [VI] und [CA] bleiben in Doku, Changelog und Commits unverändert |
| 8 | Branches und Tags | nur `main`, `develop` und die Versionstags; `archive/…` und Experimente bleiben lokal | Archive sind Arbeitsstände, keine Ergebnisse | ja |
| 9 | Releases | zu jedem Versionstag das vorhandene Archiv `EulerZiegel-x.y.z-n-Universal.zip` (App mit CLI) als Release-Anhang | lauffähig ohne Xcode auf Intel und Apple Silicon ab macOS 15; nur ad hoc signiert, nicht notarisiert: beim ersten Start „Trotzdem öffnen“ in den Systemeinstellungen oder `xattr -dr com.apple.quarantine` | vorerst ohne Archiv [VI]: Feldversuch vom 26.12.2026 auf einem fremden MacBook (macOS 15, Xcode 16.4) scheiterte, macOS bot nur „In den Papierkorb legen“; erst aktuelles Xcode und eigener Build liefen. README beschreibt das Selbstbauen. Das Archiv je Merge (AGENTS.md, Schritt 7) bleibt lokal unter `build/` für den eigenen Gebrauch; Release-Anhänge auf GitHub erst nach weiteren Feldversuchen oder mit Notarisierung |
| 10 | Mitwirkung | Fragen und Hinweise willkommen, Beiträge ohne Zusage; keine eigene Beitragsanleitung | Lernprojekt mit einer Person in der Leitung | ja |

## Teil B – mit Account

| # | Frage | Empfehlung [CA] | Begründung | Entscheidung [VI] |
| --- | --- | --- | --- | --- |
| 11 | Automatische Builds (CI) | GitHub Actions erst nach der Veröffentlichung, dann Build und Tests auf `main` | macOS-Rechenzeit ist im privaten Repository teuer, öffentlich frei | wie empfohlen: erst nach der Veröffentlichung |
| 12 | Sichtbarkeit | zuerst privat, nach Durchsicht öffentlich | in Ruhe ansehen, bevor andere es sehen | wie empfohlen |
| 13 | Remote | GitHub als zweites Remote `github`; `origin` bleibt | das Netzlaufwerk bleibt die Hauptablage | wie empfohlen |
| 14 | Account | persönlicher kostenloser Account; Name frei, auch ein Pseudonym | private Repositories sind kostenlos | wie empfohlen |
| 15 | Anmeldung | Zwei-Faktor-Anmeldung mit Authenticator-App; „Keep my email addresses private“ an | GitHub verlangt 2FA. Anmeldeadresse des Accounts getrennt von der Projektadresse (z. B. eigene Adresse für GitHub); `eulerziegel@` nur als zusätzliche, bestätigte Adresse hinterlegen, damit GitHub die Commits dem Account zuordnet | wie empfohlen: Authenticator-App, Adressen privat, Anmeldeadresse getrennt, `eulerziegel@` zusätzlich bestätigt |
| 16 | Zugang von diesem Mac | GitHub CLI `gh`, Anmeldung über den Browser | kein eigener SSH-Schlüssel nötig | wie empfohlen; [VI] installiert `gh` selbst (Homebrew läuft über ein anderes Konto) |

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
3. Teil B nach den Entscheidungen [VI]; die Schritte mit dem Account macht [VI] selbst
   (Abschnitt „Veröffentlichen“).

**Prüfung**

- Jede Frage aus Teil A hat eine Entscheidung [VI].
- In der bereinigten Kopie fehlen `docs/InternetSuche/`, `mixes/` und `misc/` in allen
  Commits; die private Adresse kommt nicht vor; Build und Tests der Kopie sind grün.
- Das Original-Repository ist unverändert.

## Veröffentlichen

Schritte mit Account, Remote und Sichtbarkeit führt [VI] selbst aus oder gibt sie einzeln frei.

1. Account anlegen, 2FA mit Authenticator-App, „Keep my email addresses private“ an,
   `eulerziegel@` als zusätzliche Adresse bestätigen (14, 15). „Block command line pushes
   that expose my email“ aus, sonst lehnt GitHub alle Commits mit der Projektadresse ab.
2. `gh` installieren und mit `gh auth login` über den Browser anmelden (16).
3. Vor dem ersten Push prüfen: `git log --all --format='%ae %ce' | sort -u` zeigt nur die
   Projektadresse; der Baum enthält keine Pfade, NAS-Adressen oder privaten Mails.
4. Privates Repository ohne README und Lizenz anlegen, Remote `github` zusätzlich zu `origin`
   (12, 13): `gh repo create <Account>/EulerZiegel --private`,
   `git remote add github https://github.com/<Account>/EulerZiegel.git`.
5. Nur `main`, `develop` und die Versionstags hochladen (8):
   `git push github main develop`, `git push github 'refs/tags/v*:refs/tags/v*'`.
6. Auf GitHub durchsehen, dann öffentlich stellen:
   `gh repo edit <Account>/EulerZiegel --visibility public --accept-visibility-change-consequences`.
7. Danach `ManPage.swift` unter „SIEHE AUCH“ auf die GitHub-Adresse umstellen (Patch-Version),
   später CI mit Build und Tests auf `main` (11).

**Später andocken**

- Notarisierung und Apple-Developer-Account, damit der Release-Anhang ohne Gatekeeper-Hinweis startet (Frage 9).
- Englische Doku und Übersetzung der App (siehe M13 und Ideen-Eingang).
