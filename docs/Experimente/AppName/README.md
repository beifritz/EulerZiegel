# App-Name und Lage der CLI im App-Paket

**Ziel**

Die App heißt nach außen wie das Projekt, `EulerZiegel`, statt `EulerZiegelApp`; die CLI
bleibt `eulerziegel`. Beides liegt weiter in einem App-Paket.

**Umfang**

- Problem: GUI und CLI lagen beide in `Contents/MacOS/`. macOS unterscheidet Groß- und
  Kleinschreibung im Dateisystem standardmäßig nicht; `EulerZiegel` und `eulerziegel` wären
  dort dieselbe Datei. Deshalb hieß die App bisher `EulerZiegelApp`.
- Verworfen [VI]: CLI umbenennen (`ez`, `ziegel`, `eulerquader` …; kurze Namen muss man sich
  verdienen), App umbenennen (`Euler-Ziegel`; Grundname ist `EulerZiegel`), getrennte Archive
  für App und CLI, verborgener Programmname `EulerZiegelApp` in `EulerZiegel.app`.
- Gewählt [VI]: CLI nach `Contents/Helpers/`, den zweiten Ort, den Apple für Hilfsprogramme
  vorsieht („Placing content in a bundle“). Modulname, Targets, Schemes und Bundle-ID
  (`de.beifritz.EulerZiegelApp`, trägt die gespeicherten Einstellungen) bleiben.

**Vorgehen**

1. App-Target: `PRODUCT_NAME = EulerZiegel`, `PRODUCT_MODULE_NAME` aus dem Target-Namen.
2. Kopierphase „Embed CLI“: Ziel `Contents/Helpers` im Paket statt Programmordner.
3. GUI: `CommandLinePanels` startet `Contents/Helpers/eulerziegel`; Menü „Über EulerZiegel“.
4. README, Projektkontext und Changelog nachziehen.

**Prüfung**

- Paketinhalt (Release): `Contents/MacOS/EulerZiegel`, `Contents/Helpers/eulerziegel`,
  `Contents/Frameworks/EulerZiegelCore.framework`; `CFBundleName` und `CFBundleExecutable`
  `EulerZiegel`; `codesign --verify --deep --strict` ohne Befund.
- Die CLI läuft aus `Helpers/` und findet den Core über `@executable_path/../Frameworks`.
- `--install` und `--uninstall` in einem temporären Home: Link, Manpage und Vervollständigung
  angelegt und entfernt; der Link startet die CLI.
- Debug und Release bauen, volle Suite, Archiv; Menübefehl „Befehlszeile einrichten…“ prüft [VI].
