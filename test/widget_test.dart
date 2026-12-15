import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:neglife/main.dart';
import 'package:neglife/reminders.dart';
import 'package:neglife/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeReminders implements Reminders {
  List<Reminder> plan = [];
  @override
  Future<void> apply(List<Reminder> p) async => plan = p;
  @override
  Future<bool> allowed() async => true;
  @override
  Future<void> requestPermission() async {}
  @override
  Future<void> showTest(List<int> cups) async {}
  @override
  Future<void> openSettings() async {}
}

void main() {
  late FakeReminders fake;
  late DateTime now;

  Future<AppStore> make([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues({'onboarded': true, ...values});
    return AppStore(
      await SharedPreferences.getInstance(),
      fake,
      clock: () => now,
    );
  }

  setUp(() async {
    await initializeDateFormatting('tr');
    fake = FakeReminders();
    now = DateTime(2026, 12, 14, 14, 30);
  });

  group('hatırlatma planı', () {
    test('hedef dolmadıysa her saat için günlük tekrar kurar', () {
      final p = planReminders(
        now: now,
        startHour: 9,
        endHour: 22,
        goalReached: false,
      );
      expect(p.length, 14);
      expect(p.every((r) => r.daily && r.at.isAfter(now)), isTrue);
      expect(p.firstWhere((r) => r.at.hour == 15).at.day, 14);
      expect(p.firstWhere((r) => r.at.hour == 14).at.day, 15);
    });

    test('hedef dolunca bugün susar, yarın tüm saatler çalar', () {
      for (var h = 0; h < 24; h++) {
        for (final (s, e) in [(9, 22), (0, 23), (8, 9)]) {
          final t = DateTime(2026, 12, 31, h, 30);
          final p = planReminders(
            now: t,
            startHour: s,
            endHour: e,
            goalReached: true,
          );
          expect(p.where((r) => r.at.day == 31), isEmpty);
          // Günlük tekrarlar bugünün kalan saatlerinde de çalmamalı.
          expect(p.where((r) => r.daily && r.at.hour > h), isEmpty);
          expect(p.where((r) => r.at.day == 1).map((r) => r.at.hour).toSet(), {
            for (var x = s; x <= e; x++) x,
          });
          expect(p.length, lessThanOrEqualTo(maxPending));
          expect(p.map((r) => r.id).toSet().length, p.length);
        }
      }
    });
  });

  test('ekleme hedefe ulaşınca susturur, geri alma yeniden kurar', () async {
    final s = await make({'goal': 1000});
    await s.add(500);
    expect(fake.plan.every((r) => r.daily), isTrue);
    final last = await s.add(500);
    expect(s.reachedToday, isTrue);
    expect(fake.plan.any((r) => !r.daily), isTrue);
    await s.remove(last);
    expect(fake.plan.every((r) => r.daily), isTrue);
    await s.setRemindersOn(false);
    expect(fake.plan, isEmpty);
  });

  test(
    'kayıtlar kalıcıdır, gün değişince sayaç sıfırlanır, seri sürer',
    () async {
      final s = await make({'goal': 1000});
      await s.add(1000);
      now = DateTime(2026, 12, 15, 10);
      final again = AppStore(
        await SharedPreferences.getInstance(),
        fake,
        clock: () => now,
      );
      expect(again.todayTotal, 0);
      expect(again.streak, 1);
      // Hedefin değişmesi geçmiş günü bozmaz.
      await again.setGoal(3000);
      expect(again.streak, 1);
    },
  );

  test('en uzun seri boş günde kırılır', () async {
    final s = await make({'goal': 1000});
    for (final d in [1, 2, 3, 5, 6]) {
      now = DateTime(2026, 12, d, 12);
      await s.add(1000);
    }
    expect(s.longestStreak, 3);
    expect(s.streak, 2);
  });

  test('arka planda eklenen su ve erteleme açık uygulamaya yansır', () async {
    final s = await make({'goal': 1000});
    final prefs = await SharedPreferences.getInstance();
    final background = AppStore(prefs, fake, clock: () => now);
    await background.snooze(const Duration(minutes: 15));
    final late = fake.plan.singleWhere((r) => r.id == snoozeId);
    expect(late.at, DateTime(2026, 12, 14, 14, 45));
    // Uygulamanın açılması ertelenen hatırlatmayı silmez.
    await s.refresh();
    expect(fake.plan.any((r) => r.id == snoozeId), isTrue);
    await background.add(400);
    await s.refresh();
    expect(s.todayTotal, 400);
    // Su içilince erteleme düşer.
    expect(fake.plan.any((r) => r.id == snoozeId), isFalse);
  });

  test('widget içecekleri bir kez ve kendi gününe işlenir', () async {
    SharedPreferences.setMockInitialValues({'onboarded': true, 'goal': 1000});
    final prefs = await SharedPreferences.getInstance();
    final box = [
      Drink(DateTime(2026, 12, 13, 23, 59), 300),
      Drink(DateTime(2026, 12, 14, 14, 0), 200),
      Drink(DateTime(2026, 12, 14, 14, 0, 0, 1), 200),
    ];
    AppStore open() =>
        AppStore(prefs, fake, clock: () => now, inbox: () async => [...box]);
    final s = open();
    await s.refresh();
    expect(s.todayTotal, 400);
    expect(s.totalOn(DateTime(2026, 12, 13)), 300);
    // Geri alınan widget kaydı yeniden eklenmez.
    await s.remove(s.drinksOn(now).last);
    await s.refresh();
    expect(s.todayTotal, 200);
    // Uygulama ile arka plan aynı anda işlese de çift kayıt olmaz.
    box.add(Drink(DateTime(2026, 12, 14, 14, 5), 600));
    final a = open(), b = open();
    await Future.wait([a.refresh(), b.refresh()]);
    await s.refresh();
    expect(s.todayTotal, 800);
  });

  test('yeniden okunan kayıt, eski nesneyle de silinebilir', () async {
    final s = await make();
    final drink = await s.add(300);
    await s.refresh();
    await s.remove(drink);
    expect(s.todayTotal, 0);
  });

  test('bardaklar sıralı saklanır ve bildirime geçer', () async {
    final s = await make();
    await s.setCup(0, 555);
    expect(s.cups, [330, 500, 555]);
    expect(fake.plan.first.cups, [330, 500, 555]);
    await s.refresh();
    expect(s.cups, [330, 500, 555]);
  });

  testWidgets('seri canlı kazandırır ve bir kez kutlanır', (tester) async {
    final s = await make({'goal': 500});
    await tester.pumpWidget(NegLifeApp(s));
    await tester.tap(find.text('500 ml'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Denizyıldızı denizine katıldı'), findsOneWidget);
    await tester.tap(find.text('Harika'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('200 ml'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Denizyıldızı denizine katıldı'), findsNothing);
    await tester.tap(find.text('Akvaryum'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1 / 7 canlı'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('kiloya göre öneri', () {
    expect(suggestedGoal(75), 2500);
    expect(suggestedGoal(250), AppStore.maxGoal);
  });

  for (final (size, scale) in const [
    (Size(320, 568), 1.0),
    (Size(360, 720), 1.3),
    (Size(412, 915), 1.0),
  ]) {
    testWidgets('ekranlar taşmadan açılır $size x$scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final s = await make();
      await tester.pumpWidget(NegLifeApp(s));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('330 ml'));
      await tester.pump(const Duration(seconds: 1));
      expect(s.todayTotal, 330);
      await tester.tap(find.text('Geri al'));
      await tester.pump(const Duration(seconds: 1));
      expect(s.todayTotal, 0);
      await tester.tap(find.text('Diğer'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('250 ml ekle'));
      await tester.pump(const Duration(seconds: 1));
      expect(s.todayTotal, 250);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Geçmiş'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Akvaryum'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Ayarlar'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Görünüm'), 150);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('ilk açılış ayarları sorar', (tester) async {
    final s = await make({'onboarded': false});
    await tester.pumpWidget(NegLifeApp(s));
    for (final label in ['Devam et', 'Devam et', 'Başla']) {
      await tester.pump(const Duration(seconds: 2));
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(s.onboarded, isTrue);
    expect(fake.plan, isNotEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
