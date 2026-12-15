import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'theme.dart';

class Reminder {
  const Reminder(this.id, this.at, {required this.daily, this.cups = const []});
  final int id;
  final DateTime at;

  /// true: her gün aynı saatte tekrarlar. false: yalnızca bir kez çalar.
  final bool daily;

  /// Bildirimin üzerinde tek dokunuşla eklenebilecek miktarlar.
  final List<int> cups;

  String get body => _bodies[at.hour % _bodies.length];
}

const _bodies = [
  'Bir bardak su içme vakti.',
  'Masandaki bardağı doldurma zamanı.',
  'Birkaç yudum bile olur, su içmeyi unutma.',
  'Saat başı geldi, suyunu iç.',
  'Kısa bir mola ver ve su iç.',
];

/// Ertelenen hatırlatma; saat numaraları (0-23) ve 100+ ile çakışmaz.
const snoozeId = 98;

/// iOS aynı anda en fazla 64 bekleyen bildirime izin verir.
const maxPending = 60;

/// Saat başı hatırlatmaları planlar.
///
/// Normalde her saat için günlük tekrarlanan tek bildirim kurulur; böylece
/// uygulama haftalarca açılmasa da çalışır. Hedefe ulaşıldıysa bugünün kalan
/// saatleri susturulmalı, ama tekrarlanan bildirim "yarından başla" diyemez.
/// Bu yüzden o saatler yarından itibaren tek seferlik olarak kurulur ve
/// uygulamanın bir sonraki açılışında yeniden günlük hâle döner.
List<Reminder> planReminders({
  required DateTime now,
  required int startHour,
  required int endHour,
  required bool goalReached,
  DateTime? snoozeAt,
  List<int> cups = const [],
}) {
  DateTime at(int hour, int day) =>
      DateTime(now.year, now.month, now.day + day, hour);

  final result = <Reminder>[
    if (snoozeAt != null && snoozeAt.isAfter(now) && !goalReached)
      Reminder(snoozeId, snoozeAt, daily: false, cups: cups),
  ];
  final silenced = <int>[];
  for (var h = startHour; h <= endHour; h++) {
    final passed = !at(h, 0).isAfter(now);
    if (goalReached && !passed) {
      silenced.add(h);
    } else {
      result.add(Reminder(h, at(h, passed ? 1 : 0), daily: true, cups: cups));
    }
  }
  if (silenced.isNotEmpty) {
    final days = ((maxPending - result.length) ~/ silenced.length).clamp(1, 14);
    for (var d = 1; d <= days; d++) {
      for (final h in silenced) {
        result.add(Reminder(d * 100 + h, at(h, d), daily: false, cups: cups));
      }
    }
  }
  return result;
}

/// Bildirim butonlarının kimlikleri.
const snoozeAction = 'snooze';
const drinkAction = 'drink:';

abstract class Reminders {
  Future<void> requestPermission();
  Future<bool> allowed();
  Future<void> apply(List<Reminder> plan);
  Future<void> showTest(List<int> cups);
  Future<void> openSettings();
}

class LocalReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future.value();

  static NotificationDetails _details(List<int> cups) => NotificationDetails(
    android: AndroidNotificationDetails(
      'water',
      'Su hatırlatmaları',
      channelDescription: 'Saat başı su içme hatırlatması',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      actions: [
        // Android en fazla üç buton gösterir.
        for (final c in cups.toSet().take(2))
          AndroidNotificationAction('$drinkAction$c', ml(c)),
        const AndroidNotificationAction(snoozeAction, '15 dk sonra'),
      ],
    ),
    iOS: const DarwinNotificationDetails(),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  /// [onAction] uygulama kapalıyken de çalışır; üst düzey bir fonksiyon olmalı.
  Future<void> init(
    DidReceiveBackgroundNotificationResponseCallback onAction,
  ) async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      onDidReceiveBackgroundNotificationResponse: onAction,
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_drop'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  @override
  Future<void> requestPermission() async {
    await _android?.requestNotificationsPermission();
    await _ios?.requestPermissions(alert: true, sound: true);
  }

  @override
  Future<bool> allowed() async {
    if (_android case final android?) {
      return await android.areNotificationsEnabled() ?? false;
    }
    return (await _ios?.checkPermissions())?.isEnabled ?? false;
  }

  /// Çağrılar sıraya girer; hızlı art arda eklemelerde planlar karışmaz.
  @override
  Future<void> apply(List<Reminder> plan) =>
      _queue = _queue.then((_) => _apply(plan)).catchError((Object e) {
        debugPrint('Hatırlatmalar kurulamadı: $e');
      });

  Future<void> _apply(List<Reminder> plan) async {
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    await _plugin.cancelAll();
    for (final r in plan) {
      await _plugin.zonedSchedule(
        id: r.id,
        title: 'Su zamanı',
        body: r.body,
        scheduledDate: tz.TZDateTime(
          tz.local,
          r.at.year,
          r.at.month,
          r.at.day,
          r.at.hour,
          r.at.minute,
          r.at.second,
        ),
        notificationDetails: _details(r.cups),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: r.daily ? DateTimeComponents.time : null,
      );
    }
  }

  @override
  Future<void> showTest(List<int> cups) => _plugin.show(
    id: 99,
    title: 'Su zamanı',
    body: 'Deneme bildirimi. Hatırlatmalar böyle görünecek.',
    notificationDetails: _details(cups),
  );

  @override
  Future<void> openSettings() async {
    await _plugin.openAppNotificationSettings();
  }
}
