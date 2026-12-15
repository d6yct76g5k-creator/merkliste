# Merkliste – 1 Klick (Prototyp 0.1)

Speichert mit einem Klick jede Seite, die dir gefällt: Mode, Schmuck, Immobilien, Design, Beauty und Marken. Die Erweiterung erkennt die Art automatisch und liest passende Merkmale aus (bei Immobilien Preis bzw. Miete, Fläche, Zimmer, Ort; bei Schmuck Feingehalt und Material; bei Möbeln das Material).

## Installieren (Chrome, Edge, Brave)
1. ZIP entpacken.
2. `chrome://extensions` öffnen (Edge: `edge://extensions`).
3. Oben rechts „Entwicklermodus“ einschalten.
4. „Entpackte Erweiterung laden“ und den entpackten Ordner wählen.
5. Das Herz-Symbol über das Puzzle-Symbol an die Leiste anheften.

## Benutzen
- **Herz-Symbol klicken:** Seite ist sofort gemerkt. Im Fenster kannst du die Kategorie ändern und eine Notiz schreiben.
- **Alt + S:** Merken ohne Klick.
- **Rechtsklick:** „Auf Merkliste speichern“, auch direkt mit Kategorie oder für einen Link oder ein Bild.
- **Meine Merkliste:** Kacheln oder Vergleichstabelle, Filter nach Kategorie, Marke/Seite, Favoriten und Suche (z. B. „München“, „Weißgold“).
- Änderst du die Kategorie eines Eintrags, merkt sich die App das für diese Website.
- Alles bleibt lokal auf deinem Rechner. Über „Exportieren“ sicherst du es als Datei.

## Weg zu Safari und iPhone
Die Erweiterung nutzt den WebExtension-Standard (Manifest V3), den auch Safari kann. Rechtsklick und Tastenkürzel sind optional, weil es sie auf dem iPhone nicht gibt.
1. Auf einem Mac mit Xcode: `xcrun safari-web-extension-converter <Ordner>` erzeugt ein Xcode-Projekt für Mac und iPhone.
2. Apple-Entwicklerkonto (99 $/Jahr), dann über TestFlight bzw. App Store verteilen.
3. Am iPhone: Safari → „Aa“ → Merkliste. Zusätzlich eine „Teilen“-Erweiterung in derselben App, damit man aus jeder App (Google, Instagram, Immobilien-Apps) über „Teilen → Merkliste“ speichern kann.
4. Damit Handy und Rechner dieselbe Liste zeigen, braucht es danach eine Synchronisierung (z. B. iCloud oder ein eigenes Konto).

## Bekannte Grenzen
- Merkmale werden aus dem Seitentext geraten und können bei manchen Seiten fehlen oder falsch sein.
- Kein Abgleich zwischen Geräten.
- „Angesehenes automatisch merken“ ist noch nicht enthalten.
