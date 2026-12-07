# Elemental Daily – Bauplan

Stand: 30. Oktober 2026 · Original (wird dort weitergepflegt): https://claude.ai/artifact/T9K1toNKM8NMMxjEVM7mpn
Design-Entwürfe online: https://claude.ai/artifact/6CpxEzYmt5EkDFiW7FWvRR (Kopien als Quelltext in `referenz/design-entwuerfe/`)

## Ziel

Eine Android-App für Menschen, die die Elementardiät machen, auch zusammen mit Mailin. Die App wird von Grund auf neu entwickelt, der bisherige Prototyp dient nur als Vorlage. Veröffentlichung zuerst im Google Play Store, iPhone eventuell später.

## Grundprinzipien

- Alles ist frei einstellbar: Jede Nutzerin legt ihren eigenen Plan, ihre Zutaten und Uhrzeiten an. Es gibt kein fest eingebautes Rezept.
- Freundlich, verspielt und motivierend, damit man gern mit der App arbeitet.
- Daten bleiben auf dem Handy, ohne Konto und ohne eigenen Server.
- Technik: Flutter. Damit entsteht zuerst die Android-App, und die iPhone-Version kann später aus demselben Code gebaut werden.

## Kalender

- Keine Kalorienzahlen mehr im Kalender, nur das Datum.
- Die Farbe zeigt, ob ein Tag angefangen oder abgeschlossen ist.
- Wird ein Tag als abgeschlossen markiert, gibt es einmalig eine Funken-Animation. Danach bleibt ein kleines Sternchen am Tag stehen.
- Monatsüberblick ohne Kalorien.
- Meilensteine mit Bakti-Sprüchen (siehe Abschnitt „Meilensteine und Bakti-Sprüche“). Der Testtag bekommt ein eigenes Symbol, die Wartetage danach einen sanften, gestrichelten Rahmen.

## Heute (Tagesansicht)

- Grundvorlage als Startpunkt: der Beispiel-Tagesablauf aus dem Fastenguide (6:00 Elektrolyte + Biofilmlöser, 6:15 Shake 1, 10:15 Binder, 12:15 Shake 2, 16:15 Binder, 18:15 Shake 3, 21:00 Elektrolyte + Biofilmlöser). Zeilen können hinzugefügt und gelöscht werden.
- Jede Zeile ist komplett bearbeitbar: Name, Hinweistext und Uhrzeit.
- Jede Zeile hat eine Art, zum Beispiel „Shake“ oder „Einnahme“.
- Uhrzeiten lassen sich direkt in der Tagesansicht ändern. Alle nachfolgenden Einträge verschieben sich um denselben Abstand.
- Änderungen gelten zunächst nur für den aktuellen Tag. Mit dem Button „Als Vorlage speichern“ werden sie für alle kommenden Tage übernommen.
- Shakes haben ein Aufklappmenü mit den geplanten Mengen aus der Vorlage. Dort können die tatsächlich abgemessenen Mengen eingetragen werden, und die Kalorien rechnen sich sofort neu.
- „Wie geht es dir?“ bleibt wie bisher (Energie, Bauchbeschwerden, Stuhlgang, Notizen).
- Neu: Hunger und Schlaf, in den Einstellungen ein- und ausschaltbar.

## Entwicklung (bisher Verlauf)

- Kurven zu Energie, Bauch, Hunger und Schlaf über die Wochen.
- Übersicht als PDF zum Exportieren, zum Beispiel für die Betreuung.

## Einstellungen

- Tagesziel in kcal (Standard: 2000). Bei einer Änderung werden die Mengen aller Zutaten im gleichen Verhältnis angepasst.
- Shakes pro Tag. Bei einer Änderung verteilt die App die Shakes neu über das Zeitfenster, andere Einnahmen rücken mit, und die Mengen pro Shake werden passend zum Tagesziel neu berechnet.
- MCT-Höchstmenge entfällt.
- Einnahmezeiten entfallen hier, sie werden in der Tagesansicht eingestellt.
- Zutaten als frei einstellbare Maske: Produktname und Kalorien pro 100 Gramm, direkt vom Etikett. Voreingestellt ist das Grundrezept aus dem Fastenguide für 2000 kcal, ohne Markennamen: 70 g Kollagenhydrolysat, 55 g Maltodextrin, 20 g MCT-Öl pro Shake. Die kcal pro 100 g werden im Einrichtungsassistenten abgefragt.
- Aminosäuren: EAA-Presslinge, SMAP-Pulver oder keine (im Einrichtungsassistenten gefragt, in den Einstellungen änderbar). Presslinge stehen als Hinweis an jedem Shake (12 am Tag bei 2000 kcal, passend zum Tagesziel umgerechnet). SMAP-Pulver kommt als Zutat „SMAP“ ins Rezept.
- Beim ersten Start ein kurzer Einrichtungsassistent für den Grundplan.
- Testtag (Standard: Tag 15), im Einrichtungsassistenten und in den Einstellungen änderbar. Alle Test-Meilensteine richten sich danach.
- „Neuen Durchgang starten“: beginnt wieder bei Tag 1, falls jemand die Diät wiederholen muss. Die bisherigen Tage bleiben im Verlauf erhalten.

## Erinnerungen

- Pro Zeile ein- und ausschaltbar, zum Beispiel an für Shakes und Binder, aus für eigene Einträge wie Tee. Die Einstellung gehört zur Zeile und wird mit „Als Vorlage speichern“ übernommen.
- Sanfte Texte im Bakti-Ton, zum Beispiel: „Zeit für Shake 2. Bakti wartet schon.“ Keine medizinischen Aussagen.
- Direkt aus der Benachrichtigung abhaken („Erledigt“), ohne die App zu öffnen. Bakti-Hüpfer und Fortschritt zählen dann ganz normal.
- „Später erinnern“ verschiebt die Erinnerung um 15 Minuten.
- Ruhezeit in den Einstellungen ein- und ausschaltbar (Standard: aus, weil der Tagesplan früh beginnt; eingeschaltet 23 bis 7 Uhr, Zeiten änderbar). In dieser Zeit kommen keine Erinnerungen.
- Erinnerungen wandern mit: Wird eine Uhrzeit verschoben (auch das automatische Nachrücken der folgenden Einträge), verschieben sich die Erinnerungen automatisch. Bereits abgehakte Zeilen erinnern nicht mehr.
- Erinnerungen funktionieren offline und ohne Server, direkt auf dem Handy, auch wenn die App geschlossen ist und nach einem Neustart des Handys.
- Beim ersten Start (im Einrichtungsassistenten) fragt die App einmal freundlich um Erlaubnis für Benachrichtigungen. Wird sie abgelehnt, läuft die App normal weiter, und in den Einstellungen gibt es einen Hinweis, wie man sie später einschaltet.
- In den Einstellungen gibt es einen Hauptschalter „Erinnerungen“, um alle auf einmal an- oder auszuschalten.

## Datensicherung

- Daten liegen nur auf dem Handy.
- Automatische Android-Sicherung über das Google-Konto, damit beim Handywechsel nichts verloren geht.
- Kein Export/Import als Datei (entschieden am 31.10.2026: Die Diät macht man meist nur einmal, für den Handywechsel reicht die Android-Sicherung).
- Kein Import der alten Sicherung aus dem Prototyp (entschieden am 30.10.2026, wird nicht gebraucht).

## Design

- Gewählter Stil: Minz-Koralle (siehe `referenz/design-entwuerfe/`). Sonnenpop und Lavendelwolke sind verworfen.
- Farben nach 70-20-10: etwa 70 % helles Mint (#E6F6EC) und Weiß für Ruhe, 20 % Koralle (#FF8A6B) nur für „Als Nächstes“, Aktionen und Feiern, 10 % Gelb (#FFD84D) für Belohnung (Fortschrittsring, Sternchen, Erledigt-Button). Schrift dunkelgrün (#17392E) statt Schwarz. Hinweise wie Abstände zum Binder in sanftem Blau statt Rot.
- Weitere Farben aus den Entwürfen: Grün für Aktiv/Geschafft #1F7A5C, Text gedämpft #4C7466, Mint-Hell #DDF2E6, Bakti-Mint #7FD4A8, Bäckchen #FF9B85, Info-Blau Hintergrund #E5EEFC / Text #2D5B9E.
- Schrift: Nunito, runde und freundliche Formen, große Radien, keine harten Konturen.
- Maskottchen Bakti: kleine, runde, mintgrüne Darmbakterie mit glänzenden Augen und rosa Bäckchen. Bakti hat Stimmungen: morgens verschlafen, tagsüber fröhlich, beim Abhaken ein kleiner Hüpfer, abends zufrieden, bei Tagesabschluss Feier mit Konfetti. Die Sprüche passen sich dem Fortschritt an. (SVG-Zeichnungen in `referenz/design-entwuerfe/Bakti-Stimmungen.html`.)
- Heute: oben nur „Tag X“ ohne Datum, rechts ein gelber Fortschrittsring. Erledigte Punkte sind zu „X erledigt“ zusammengeklappt (aufklappbar, mit „Zurück“). Die Korallen-Karte „Als Nächstes“ zeigt Uhrzeit, Name, Hinweis und den Erledigt-Button, bei Shakes zusätzlich „Ist-Mengen anpassen“. Zwischen allen Zeilen gibt es Plus-Knöpfe zum Einfügen.
- Symbole je Art, jeweils mit eigener zarter Farbe: Becher für Shake, Tropfen für Elektrolyte, Kapsel für Binder und Nahrungsergänzung, Blatt für eigene Einträge.
- Weiche Animationen: Zeilen gleiten herein, Knöpfe geben beim Tippen nach, der Ring füllt sich fließend, Funken nur einmal beim Tagesabschluss.
- Kalender: keine Kalorien. Geschaffte Tage grün mit Sternchen, angefangene hellmint, heute mit Korallen-Rand. Endloses Blättern Monat für Monat plus „Heute“-Knopf. Jahresansicht erst später.

## Meilensteine und Bakti-Sprüche

Gezählt werden abgeschlossene Tage, keine Serie: Wer mal einen Tag nicht schafft, verliert keinen Fortschritt. Die Diät läuft auch in der Wartezeit nach dem Test weiter, diese Tage zählen und werden normal gefeiert. Die Test-Meilensteine richten sich nach dem eingestellten Testtag (Standard: Tag 15, Ergebnis nach 3–4 Tagen). Die Texte bleiben ermutigend und treffen keine medizinischen Aussagen.

| Wann | Titel | Bakti sagt |
| --- | --- | --- |
| Tag 1 | Der erste Schritt | „Du hast angefangen. Das ist oft der schwerste Teil!“ |
| Tag 3 | Durchgehalten | „Drei Tage! Die ersten sind oft die zähesten, und du bist noch da.“ |
| Tag 5 | Eingewöhnung geschafft | „Jetzt kommt Rhythmus in die Sache.“ |
| Tag 7 | Eine Woche geschafft | „Eine ganze Woche! Ich mache einen extra großen Hüpfer für dich.“ |
| Tag 10 | Die Wende | „Ab jetzt kommt Bewegung in die Sache. Wenn du dich gerade schlapp fühlst: Das darf sein. Gönn dir Ruhe.“ |
| 3 Tage vor dem Test (Tag 12) | Endspurt | „Nur noch wenige Tage bis zum Test. Du bist so weit gekommen!“ |
| Tag vor dem Test (Tag 14) | Morgen ist Testtag | „Morgen ist der große Tag. Ich drück dir alle Wimpern!“ |
| Testtag (Tag 15) | Testtag | „Du hast es bis hierher geschafft. Egal wie das Ergebnis wird: Das war richtig stark.“ |
| Wartezeit (Tag 16–19) | Warten aufs Ergebnis | wechselnde Sprüche, siehe unten |

Wartezeit nach dem Test (wechselnd):

- „Warten ist auch eine Leistung. Atme durch.“
- „Ich bin auch ganz gespannt! Wir warten zusammen.“
- „Egal, was rauskommt: Du hast alles gegeben.“
- „Noch ein bisschen Geduld. Du schaffst das.“

Bakti im Tagesverlauf:

- Morgens, noch nichts erledigt: „Guten Morgen… *gähn*… Lass uns sanft starten.“
- Erster Punkt erledigt: „Der Anfang ist gemacht!“
- Etwa die Hälfte erledigt: „Halber Tag, halbe Miete. Du machst das gut.“
- Nur noch einer offen: „Nur noch einer! Fast geschafft.“
- Tag abgeschlossen: „Tag geschafft!“ (mit Konfetti)
- Einen eigenen Abendspruch gibt es nicht (entschieden am 07.12.2026). Diese Sprüche gelten vorläufig, bis die neuen Etappen-Sprüche kommen.

## Ende der Diät

- Die Diät endet nicht automatisch, sondern wenn die Nutzerin sie abschließt, weil das Ergebnis mal nach 3, mal nach 4 Tagen kommt.
- Ab dem ersten Wartetag erscheint unter der Tagesansicht ein sanfter Knopf: „Ergebnis da? Diät abschließen“.
- Beim Abschließen optional ein freies Notizfeld für das Testergebnis, neutral und ohne Bewertung.
- Danach feiert Bakti groß (Konfetti, Hüpfer): „Du hast es wirklich durchgezogen. Ich bin so stolz auf dich!“
- Abschlusskarte mit Bilanz: Anzahl geschaffter Tage, Sternchen-Reihe und die Kurven aus der Entwicklung auf einen Blick, darunter der Knopf „Übersicht als PDF“.
- Im Kalender bekommt der letzte Tag ein eigenes Abschluss-Symbol (z. B. Pokal oder großer Stern).
- Anschließend zeigt die App statt der Tagesansicht die Abschlusskarte, alles bleibt nachlesbar. Ein neuer Durchgang startet über die Einstellungen.

## Offene Punkte

- Später: Jahresansicht im Kalender, iPhone-Version.
- Für den Play Store: Google-Entwicklerkonto (einmalig etwa 25 US-Dollar), Datenschutzerklärung und Hinweis, dass die App keine medizinische Beratung ersetzt.
