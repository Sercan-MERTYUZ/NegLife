import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reminders.dart';
import 'store.dart';

const _portName = 'neglife.changes';
const _widgetClass = 'com.sercanmertyuz.neglife.WaterWidget';

Future<void> _queue = Future.value();

/// Uygulama ekranda değilken yapılan işi sıraya sokar. Widget'a art arda
/// dokunulunca her dokunuş bir öncekinin kaydını görür.
Future<void> _inBackground(Future<void> Function(AppStore) work) =>
    _queue = _queue
        .then((_) => _run(work).timeout(const Duration(seconds: 12)))
        .catchError((Object e) {
          debugPrint('Arka plan işlemi başarısız: $e');
        });

Future<void> _run(Future<void> Function(AppStore) work) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final reminders = LocalReminders();
  await reminders.init(onNotificationAction);
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  await work(
    AppStore(
      prefs,
      reminders,
      publish: (s) => publishWidget(s, animate: true),
      inbox: readWidgetInbox,
    ),
  );
  // Uygulama o sırada açıksa ekranını yenilesin.
  IsolateNameServer.lookupPortByName(_portName)?.send(null);
}

@pragma('vm:entry-point')
Future<void> onNotificationAction(NotificationResponse response) async {
  final action = response.actionId ?? '';
  if (action == snoozeAction) {
    await _inBackground((s) => s.snooze(const Duration(minutes: 15)));
  } else if (action.startsWith(drinkAction)) {
    final ml = int.parse(action.substring(drinkAction.length));
    await _inBackground((s) => s.add(ml));
  }
}

/// Widget'a dokununca InboxRunner.kt bu girişi ekransız çalıştırır.
@pragma('vm:entry-point')
void widgetInbox() {
  WidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('neglife/inbox');
  channel.setMethodCallHandler((_) => _inBackground((s) => s.refresh()));
  channel.invokeMethod<void>('ready');
}

/// Widget'tan eklenip henüz kayıtlara işlenmemiş içecekler.
Future<List<Drink>> readWidgetInbox() async {
  final raw = await HomeWidget.getWidgetData<String>('inbox') ?? '';
  return [
    for (final item in raw.split(';'))
      if (item.split(':') case [final at, final ml])
        Drink(
          DateTime.fromMillisecondsSinceEpoch(int.parse(at)),
          int.parse(ml),
        ),
  ];
}

void listenForBackgroundChanges(VoidCallback onChange) {
  final port = ReceivePort()..listen((_) => onChange());
  IsolateNameServer.removePortNameMapping(_portName);
  IsolateNameServer.registerPortWithName(port.sendPort, _portName);
}

/// Widget gün değişimini kendisi anlasın diye tarih de yazılır. Su widget'tan
/// ya da bildirimden eklendiyse [animate] ile damla animasyonu oynatılır.
Future<void> publishWidget(AppStore store, {bool animate = false}) async {
  final d = store.today;
  final state = [
    d.year * 10000 + d.month * 100 + d.day,
    store.todayTotal,
    store.goal,
    ...store.cups,
    store.inboxSeen,
  ].join('|');
  await HomeWidget.saveWidgetData('animate', animate);
  await HomeWidget.saveWidgetData('state', state);
  await HomeWidget.updateWidget(qualifiedAndroidName: _widgetClass);
}

Future<void> pinWidget() =>
    HomeWidget.requestPinWidget(qualifiedAndroidName: _widgetClass);
