# Elemental Daily – Hinweise für Claude Code

## Worum es geht

Wir bauen die Android-App **Elemental Daily** neu: einen freundlichen Tagesbegleiter für Menschen auf Elementardiät. Alles, was gebaut werden soll, steht in `BAUPLAN.md`. Das ist die verbindliche Grundlage. Bei Widersprüchen gilt der Bauplan, bei Unklarheiten erst fragen.

## Mit wem du arbeitest

- Sabrina ist keine Programmiererin. Sie hat den ersten Prototyp mit ChatGPT gebaut.
- Erkläre alles auf Deutsch, in einfachen Worten, ohne Fachjargon. Wenn ein Fachwort nötig ist, erkläre es in einem halben Satz.
- Arbeite in kleinen Schritten. Zeig nach jedem Schritt, was jetzt geht, und sag, was als Nächstes kommt.
- Bevor du etwas installierst oder größere Entscheidungen triffst, sag kurz, warum, und frag nach.
- Wenn Sabrina etwas selbst tun muss (z. B. am Handy etwas einschalten), gib klare Klick-für-Klick-Anweisungen.

## Rahmen

- Computer: Windows-Laptop (ThinkPad). Test-Handy: Google Pixel 5a (Android), per USB-Kabel.
- Technik: Flutter (siehe Bauplan). Zuerst Android, iPhone eventuell später aus demselben Code.
- Keine Server, kein Konto. Daten lokal auf dem Handy, Android Auto-Backup über das Google-Konto. Kein Export/Import als Datei (entschieden am 31.10.2026).
- Die App gibt keine medizinischen Empfehlungen. Texte bleiben ermutigend und neutral.

## Was in diesem Ordner liegt

- `BAUPLAN.md` – der vollständige Plan (Funktionen, Design, Meilensteine, Sprüche).
- `referenz/design-entwuerfe/` – Quelltext der gewählten Design-Entwürfe (Minz-Koralle): Heute, Kalender, Entwicklung, Einstellungen und Baktis Stimmungen als SVG. Das sind Entwürfe in einem Design-Format, nicht direkt im Browser lauffähig. Nutze sie als Vorlage für Farben, Abstände, Texte und für Baktis SVG-Zeichnungen.
- `referenz/alter-prototyp/` – der alte Web-Prototyp (Version 23). Nur zum Nachschauen, wie bisher gerechnet wurde. Bekannte Schwächen: fester Tagesplan im Code, Daten nur im Browser, heimliches Überschreiben von Werten, 2-Shake-Modus ließ einfach Shake 3 weg.
- `daten/elemental-daily-backup-2026-10-18.json` – Sabrinas echte Sicherung aus dem Prototyp (enthält Gesundheitsangaben, vertraulich behandeln). Wird nicht importiert (entschieden am 30.10.2026), nicht verwenden.

## Vorgeschlagene Reihenfolge

1. Entwicklungsumgebung einrichten (Flutter, Android-Werkzeuge) und eine leere App aufs Pixel bringen.
2. Datenmodell und lokale Speicherung.
3. Heute-Ansicht mit Vorlage, Abhaken, „Als Nächstes“-Karte, Ist-Mengen.
4. Einstellungen und Einrichtungsassistent.
5. Kalender mit Funken und Meilensteinen.
6. Entwicklung (Kurven, PDF).
7. Ende der Diät, Feinschliff.
8. Vorbereitung für den Play Store.
