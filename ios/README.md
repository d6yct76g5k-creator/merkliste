# Merkliste – iPhone-App (Entwurf 0.1)

Native iPhone-App mit **„Merken“ im Teilen-Menü** jeder App. In Safari werden Bild, Preis, Marke und Merkmale (bei Immobilien Preis/Miete, m², Zimmer, Ort; bei Schmuck Feingehalt/Material) direkt aus der Seite gelesen. Die Zuordnung nutzt dieselben Regeln wie Web-Version und Chrome-Erweiterung (`Shared/Logic.js`, läuft über JavaScriptCore).

## Aufbau
- `App/` – Sammlung: Kategorien, Suche, Marken, Detail mit Notiz/Favorit, Vergleich, Sichern/Wiederherstellen
- `ShareExtension/` – „Merken“ im Teilen-Menü; `Preprocess.js` liest die Safari-Seite aus
- `Shared/` – Datenmodell, Speicher (gemeinsamer App-Group-Ordner), Zuordnung
- `project.yml` – Projektbeschreibung für XcodeGen (daraus entsteht das Xcode-Projekt)
- `tools/build-logic.sh` – erzeugt `Shared/Logic.js` neu, wenn sich die Regeln ändern

## Bauen am Mac
1. Xcode aus dem App Store installieren, dann im Terminal `brew install xcodegen`.
2. In `project.yml` alle `com.example.merkliste` durch eine eigene Kennung ersetzen (z. B. `de.deinname.merkliste`), auch die App Group `group.com.example.merkliste`, und bei `DEVELOPMENT_TEAM` deine Team-ID eintragen. Die App Group auch in `Shared/Models.swift` (`AppGroup.id`) anpassen.
3. `xcodegen generate`, dann `Merkliste.xcodeproj` öffnen.
4. iPhone per Kabel verbinden, oben als Ziel wählen, ▶︎ drücken.
5. Am iPhone: in Safari Teilen → „Merken“ (beim ersten Mal unter „Mehr“ einschalten).

## Ohne Mac
Jeder Push baut die App über GitHub Actions auf einem Mac-Rechner (siehe `.github/workflows/ios.yml`) und prüft, ob alles kompiliert. Für TestFlight kommen später ein App-Store-Connect-API-Schlüssel und Signier-Zertifikate als GitHub-Secrets dazu.

## Noch offen
- Noch nie auf einem echten Gerät gelaufen – der erste Bau zeigt, was angepasst werden muss.
- App-Symbol fehlt noch.
- Kein Abgleich mit der Web-Version oder zwischen Geräten (später z. B. über iCloud).
