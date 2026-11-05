// Erinnerungen auf dem Handy: Erlaubnis fragen, Benachrichtigungen
// einplanen und die Knöpfe „Erledigt“ und „Später erinnern“ verarbeiten.
// Alles läuft direkt auf dem Handy, ohne Internet und ohne Server.
// Android zeigt geplante Erinnerungen auch bei geschlossener App und plant
// sie nach einem Neustart des Handys selbst wieder ein.

import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdaten;
import 'package:timezone/timezone.dart' as tz;

import '../daten/modell.dart';
import '../daten/speicher.dart';
import '../design.dart';
import '../zustand.dart';
import 'erinnerungs_plan.dart';

/// Was die App von den Benachrichtigungen braucht. In Tests gibt es dafür
/// eine Attrappe, auf dem Handy [HandyBenachrichtigungen].
abstract class Benachrichtigungen {
  /// Plant alle Erinnerungen neu, z. B. nach dem Abhaken oder wenn eine
  /// Uhrzeit verschoben wurde.
  void neuPlanen(AppDaten daten);

  /// Ob die App Benachrichtigungen zeigen darf.
  Future<bool> erlaubt();

  /// Fragt um Erlaubnis. Gibt zurück, ob sie jetzt erteilt ist.
  Future<bool> erlauben();

  /// Ob Erinnerungen auf die Minute pünktlich kommen dürfen.
  Future<bool> puenktlichErlaubt();

  /// Öffnet die Android-Seite „Wecker und Erinnerungen“ für die App.
  Future<void> puenktlichErlauben();

  /// Öffnet die Android-Einstellungen für Benachrichtigungen dieser App.
  Future<void> einstellungenOeffnen();
}

const _kanal = 'erinnerungen';
const _erledigt = 'erledigt';
const _spaeter = 'spaeter';

/// Unter diesem Namen meldet sich die offene App, damit „Erledigt“ in einer
/// Benachrichtigung bei ihr ankommt statt an ihr vorbei in der Datei.
const _appPortName = 'elemental-daily-app';

class HandyBenachrichtigungen implements Benachrichtigungen {
  HandyBenachrichtigungen._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Timer? _warten;
  Future<void> _letztePlanung = Future.value();
  ReceivePort? _port;

  /// Richtet alles ein. Einmal beim App-Start aufrufen.
  static Future<HandyBenachrichtigungen> starten() async {
    await _vorbereiten();
    return HandyBenachrichtigungen._();
  }

  static Future<void> _vorbereiten() async {
    tzdaten.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Berlin'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_benachrichtigung'),
      ),
      onDidReceiveBackgroundNotificationResponse: benachrichtigungImHintergrund,
    );
  }

  /// Verbindet die offene App mit den Knöpfen in den Benachrichtigungen.
  void mitAppVerbinden(AppZustand zustand) {
    _port?.close();
    final port = _port = ReceivePort();
    IsolateNameServer.removePortNameMapping(_appPortName);
    IsolateNameServer.registerPortWithName(port.sendPort, _appPortName);
    port.listen((nachricht) {
      if (nachricht case [
        final SendPort antwort,
        final String datum,
        final String eintragId,
      ]) {
        zustand.ausBenachrichtigungAbhaken(datum, eintragId);
        antwort.send(true);
      }
    });
  }

  @override
  void neuPlanen(AppDaten daten) {
    // Kurz warten: Oft kommen mehrere Änderungen direkt nacheinander.
    _warten?.cancel();
    _warten = Timer(const Duration(milliseconds: 400), () {
      _letztePlanung = _letztePlanung.then((_) async {
        try {
          await planen(daten, DateTime.now());
        } catch (_) {
          // Klappt das Planen einmal nicht, läuft die App trotzdem weiter.
        }
      });
    });
  }

  /// Gleicht die geplanten Erinnerungen mit dem Plan ab.
  static Future<void> planen(AppDaten daten, DateTime jetzt) async {
    final android = _android;
    if (android == null) return;
    final soll = erinnerungenBerechnen(daten, jetzt);
    final sollNummern = {for (final e in soll) e.nummer};

    // Was nicht mehr passt, fällt weg: abgehakt, verschoben, ausgeschaltet.
    for (final alt in await _plugin.pendingNotificationRequests()) {
      final erinnerung = Erinnerung.ausZusatz(alt.payload);
      final behalten = switch (erinnerung) {
        null => false,
        Erinnerung(spaeter: true) => spaeterNochGueltig(daten, erinnerung),
        _ => sollNummern.contains(alt.id),
      };
      if (!behalten) await _plugin.cancel(id: alt.id);
    }

    // Schon angezeigte Erinnerungen zu abgehakten Zeilen wegräumen.
    for (final tag in [
      datumText(jetzt.subtract(const Duration(days: 1))),
      datumText(jetzt),
    ]) {
      for (final id in daten.tage[tag]?.erledigt ?? const <String>{}) {
        await _plugin.cancel(id: erinnerungsNummer(tag, id));
        await _plugin.cancel(id: erinnerungsNummer(tag, id, spaeter: true));
      }
    }

    final modus = await android.canScheduleExactNotifications() == true
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final erinnerung in soll) {
      await _einplanen(erinnerung, modus);
    }
  }

  static Future<void> _einplanen(
    Erinnerung erinnerung,
    AndroidScheduleMode modus,
  ) async {
    try {
      await _plugin.zonedSchedule(
        id: erinnerung.nummer,
        scheduledDate: tz.TZDateTime.from(erinnerung.zeit, tz.local),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _kanal,
            'Erinnerungen',
            channelDescription: 'Sanfte Erinnerungen an deinen Tagesplan',
            importance: Importance.high,
            priority: Priority.high,
            icon: 'ic_benachrichtigung',
            color: koralle,
            category: AndroidNotificationCategory.reminder,
            styleInformation: BigTextStyleInformation(erinnerung.text),
            actions: const [
              AndroidNotificationAction(_erledigt, 'Erledigt'),
              AndroidNotificationAction(_spaeter, 'Später erinnern'),
            ],
          ),
        ),
        androidScheduleMode: modus,
        title: erinnerung.titel,
        body: erinnerung.text,
        payload: erinnerung.zusatz,
      );
    } catch (_) {
      // Zum Beispiel, wenn die Zeit inzwischen schon vorbei ist.
    }
  }

  @override
  Future<bool> erlaubt() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<bool> erlauben() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<bool> puenktlichErlaubt() async =>
      await _android?.canScheduleExactNotifications() ?? false;

  @override
  Future<void> puenktlichErlauben() async =>
      _android?.requestExactAlarmsPermission();

  @override
  Future<void> einstellungenOeffnen() async =>
      _android?.openAppNotificationSettings();
}

/// Wird von Android aufgerufen, wenn in einer Benachrichtigung „Erledigt“
/// oder „Später erinnern“ getippt wird, auch wenn die App geschlossen ist.
@pragma('vm:entry-point')
Future<void> benachrichtigungImHintergrund(NotificationResponse antwort) async {
  final erinnerung = Erinnerung.ausZusatz(antwort.payload);
  if (erinnerung == null) return;

  if (antwort.actionId == _erledigt &&
      await _anOffeneAppGeben(erinnerung.datum, erinnerung.eintragId)) {
    // Die App ist offen und hat selbst abgehakt und neu geplant.
    return;
  }

  await HandyBenachrichtigungen._vorbereiten();
  final speicher = await Speicher.oeffnen();
  final daten = await speicher.laden();
  final jetzt = DateTime.now();

  switch (antwort.actionId) {
    case _erledigt:
      // Die App ist zu: selbst in der Datei abhaken. Beim nächsten Öffnen
      // sind Häkchen und Fortschritt da.
      final zustand = AppZustand(daten, speicher: speicher);
      zustand.ausBenachrichtigungAbhaken(
        erinnerung.datum,
        erinnerung.eintragId,
      );
      await zustand.fertigGespeichert();
      await HandyBenachrichtigungen.planen(daten, jetzt);
    case _spaeter:
      final neu = erinnerung.spaeterAb(jetzt);
      // In der Ruhezeit kommt nichts, auch keine verschobene Erinnerung.
      if (zeitInRuhezeit(neu.zeit, daten.einstellungen)) return;
      final modus =
          await HandyBenachrichtigungen._android
                  ?.canScheduleExactNotifications() ==
              true
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      await HandyBenachrichtigungen._einplanen(neu, modus);
  }
}

/// Gibt „Erledigt“ an die offene App weiter. Antwortet sie nicht innerhalb
/// von zwei Sekunden, läuft sie nicht, und es wird direkt in der Datei
/// abgehakt. So schreiben nie zwei gleichzeitig in die Datei.
Future<bool> _anOffeneAppGeben(String datum, String eintragId) async {
  final app = IsolateNameServer.lookupPortByName(_appPortName);
  if (app == null) return false;
  final antwort = ReceivePort();
  try {
    app.send([antwort.sendPort, datum, eintragId]);
    return await antwort.first.timeout(
          const Duration(seconds: 2),
          onTimeout: () => false,
        ) ==
        true;
  } finally {
    antwort.close();
  }
}
