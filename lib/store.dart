import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reminders.dart';

class Drink {
  const Drink(this.at, this.ml);
  final DateTime at;
  final int ml;

  Map<String, dynamic> toJson() => {'t': at.millisecondsSinceEpoch, 'ml': ml};
  factory Drink.fromJson(Map<String, dynamic> j) =>
      Drink(DateTime.fromMillisecondsSinceEpoch(j['t'] as int), j['ml'] as int);
}

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Yaz saati geçişlerinden etkilenmemek için Duration yerine takvim günü kullanır.
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

String _key(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Kiloya göre başlangıç önerisi (kilo × 33 ml, 100 ml'ye yuvarlanır).
int suggestedGoal(int kg) =>
    ((kg * 33 / 100).round() * 100).clamp(AppStore.minGoal, AppStore.maxGoal);

class AppStore extends ChangeNotifier {
  AppStore(
    this._prefs,
    this.reminders, {
    DateTime Function()? clock,
    this.publish,
    this.inbox,
  }) : _clock = clock ?? DateTime.now {
    _load();
  }

  void _load() {
    goal = _prefs.getInt('goal') ?? 2500;
    startHour = _prefs.getInt('startHour') ?? 9;
    endHour = _prefs.getInt('endHour') ?? 22;
    remindersOn = _prefs.getBool('remindersOn') ?? true;
    onboarded = _prefs.getBool('onboarded') ?? false;
    themeMode = ThemeMode.values.byName(_prefs.getString('theme') ?? 'system');
    cups = [
      for (final c
          in _prefs.getStringList('cups') ?? const ['200', '330', '500'])
        int.parse(c),
    ];
    resting = {...?_prefs.getStringList('resting')};
    greeted = _prefs.getInt('greeted') ?? 0;
    inboxSeen = _prefs.getInt('inboxSeen') ?? 0;
    final snooze = _prefs.getInt('snooze');
    _snoozeAt = snooze == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(snooze);
    _drinks.clear();
    _totals.clear();
    _goals.clear();
    final raw = _prefs.getString('drinks');
    if (raw != null) {
      for (final j in jsonDecode(raw) as List) {
        final d = Drink.fromJson(j as Map<String, dynamic>);
        _drinks.add(d);
        _count(d, d.ml);
      }
    }
    final goals = _prefs.getString('goals');
    if (goals != null) {
      _goals.addAll((jsonDecode(goals) as Map).cast<String, int>());
    }
  }

  static const minGoal = 500;
  static const maxGoal = 5000;

  /// Bu değerin üzerindeki hedeflerde uyarı gösterilir.
  static const highGoal = 4000;

  /// Bir saat içinde bundan fazlası içilirse uyarı gösterilir.
  static const hourlyLimit = 1000;

  final SharedPreferences _prefs;
  final Reminders reminders;

  /// Ana ekran widget'ını günceller.
  final Future<void> Function(AppStore)? publish;

  /// Widget'tan eklenmiş içecekleri okur.
  final Future<List<Drink>> Function()? inbox;

  /// Kayıtlara alınmış son widget içeceğinin zamanı (ms).
  late int inboxSeen;
  final DateTime Function() _clock;
  final List<Drink> _drinks = [];

  /// Gün toplamları; takvim ve seri hesabı tüm kayıtları taramasın diye.
  final Map<DateTime, int> _totals = {};

  void _count(Drink d, int ml) =>
      _totals.update(dayOf(d.at), (v) => v + ml, ifAbsent: () => ml);

  /// Su içilen her günün o günkü hedefi; hedef değişince geçmiş bozulmasın diye.
  final Map<String, int> _goals = {};

  late int goal, startHour, endHour;
  late bool remindersOn, onboarded;
  late ThemeMode themeMode;

  /// Ana ekran, bildirim ve widget'taki üç hazır miktar, küçükten büyüğe.
  late List<int> cups;

  /// Kazanıldığı hâlde kullanıcının denizde göstermediği canlılar.
  late Set<String> resting;

  /// Kutlaması gösterilmiş en uzun seri.
  late int greeted;
  DateTime? _snoozeAt;

  /// Okuma sürerken yapılan değişikliğin üzerine yazmamak için sayaç.
  int _edits = 0;
  bool notificationsAllowed = true;

  DateTime get now => _clock();
  DateTime get today => dayOf(now);

  List<Drink> drinksOn(DateTime day) {
    final d = dayOf(day);
    return _drinks.where((e) => dayOf(e.at) == d).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
  }

  int totalOn(DateTime day) => _totals[dayOf(day)] ?? 0;
  int goalOn(DateTime day) =>
      dayOf(day) == today ? goal : _goals[_key(day)] ?? goal;
  bool reachedOn(DateTime day) => totalOn(day) >= goalOn(day);

  int get todayTotal => totalOn(today);
  bool get reachedToday => reachedOn(today);

  int get lastHourTotal {
    final from = now.subtract(const Duration(hours: 1));
    return _drinks.where((e) => e.at.isAfter(from)).fold(0, (s, e) => s + e.ml);
  }

  /// Üst üste hedef tutturulan gün sayısı. Bugün henüz dolmadıysa seri bozulmaz.
  int get streak {
    var day = reachedToday ? today : addDays(today, -1);
    var n = 0;
    while (reachedOn(day)) {
      n++;
      day = addDays(day, -1);
    }
    return n;
  }

  int get longestStreak {
    var best = 0, run = 0;
    DateTime? last;
    for (final day in _totals.keys.toList()..sort()) {
      if (!reachedOn(day)) continue;
      run = last != null && addDays(last, 1) == day ? run + 1 : 1;
      if (run > best) best = run;
      last = day;
    }
    return best;
  }

  /// Uyanık saatlere eşit dağıtılınca şu ana kadar içilmiş olması gereken miktar.
  int get expectedByNow {
    final start = today.add(Duration(hours: startHour));
    final passed = now.difference(start).inMinutes;
    final span = (endHour - startHour) * 60;
    return (goal * (passed / span).clamp(0.0, 1.0)).round();
  }

  Future<Drink> add(int ml) async {
    final drink = Drink(now, ml);
    _edits++;
    _snoozeAt = null;
    _drinks.add(drink);
    _count(drink, ml);
    _goals[_key(today)] = goal;
    notifyListeners();
    await _saveDrinks();
    await syncReminders();
    return drink;
  }

  Future<void> remove(Drink drink) async {
    // Diskten yeniden okunan kayıtlar yeni nesnelerdir, o yüzden değere bakılır.
    final i = _drinks.indexWhere((d) => d.at == drink.at && d.ml == drink.ml);
    if (i < 0) return;
    _edits++;
    _drinks.removeAt(i);
    _count(drink, -drink.ml);
    notifyListeners();
    await _saveDrinks();
    await syncReminders();
  }

  Future<void> _saveDrinks() async {
    await _prefs.setString('drinks', jsonEncode(_drinks));
    await _prefs.setString('goals', jsonEncode(_goals));
    await _prefs.setInt('inboxSeen', inboxSeen);
    if (_snoozeAt == null) await _prefs.remove('snooze');
    await publish?.call(this);
  }

  /// Bildirimden ertelenince saat başını beklemeden bir kez daha hatırlatır.
  Future<void> snooze(Duration wait) async {
    _snoozeAt = now.add(wait);
    await _prefs.setInt('snooze', _snoozeAt!.millisecondsSinceEpoch);
    await syncReminders();
  }

  Future<void> setCup(int index, int ml) async {
    cups = [...cups]
      ..[index] = ml
      ..sort();
    notifyListeners();
    await _prefs.setStringList('cups', [for (final c in cups) '$c']);
    await publish?.call(this);
    await syncReminders();
  }

  Future<void> toggleResting(String id) async {
    resting = resting.contains(id)
        ? ({...resting}..remove(id))
        : {...resting, id};
    notifyListeners();
    await _prefs.setStringList('resting', resting.toList());
  }

  Future<void> markGreeted() async {
    greeted = longestStreak;
    await _prefs.setInt('greeted', greeted);
  }

  Future<void> setGoal(int ml) async {
    _edits++;
    goal = ml.clamp(minGoal, maxGoal);
    if (_goals.containsKey(_key(today))) _goals[_key(today)] = goal;
    notifyListeners();
    await _prefs.setInt('goal', goal);
    await _prefs.setString('goals', jsonEncode(_goals));
    await publish?.call(this);
    await syncReminders();
  }

  Future<void> setHours(int start, int end) async {
    assert(start < end);
    startHour = start;
    endHour = end;
    notifyListeners();
    await _prefs.setInt('startHour', start);
    await _prefs.setInt('endHour', end);
    await syncReminders();
  }

  Future<void> setRemindersOn(bool on) async {
    remindersOn = on;
    notifyListeners();
    await _prefs.setBool('remindersOn', on);
    if (on) await reminders.requestPermission();
    await refresh();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await _prefs.setString('theme', mode.name);
  }

  Future<void> finishOnboarding() async {
    await reminders.requestPermission();
    onboarded = true;
    await _prefs.setBool('onboarded', true);
    await refresh();
  }

  /// Uygulama açılınca, öne gelince ve gün değişince çağrılır.
  Future<void> refresh() async {
    // Bildirim ve widget kayıtları arka planda, başka bir izolede yazılır.
    final edits = _edits;
    await _prefs.reload();
    if (edits == _edits) _load();
    await _takeInbox();
    await publish?.call(this);
    if (onboarded) {
      notificationsAllowed = await reminders.allowed();
      await syncReminders();
    }
    notifyListeners();
  }

  /// Widget içeceklerini kendi zamanlarıyla kayıtlara ekler. Yarıda kesilip
  /// yeniden çalışsa da aynı içecek iki kez eklenmez.
  Future<void> _takeInbox() async {
    final items = await inbox?.call() ?? const <Drink>[];
    final fresh = [
      for (final d in items)
        if (d.at.millisecondsSinceEpoch > inboxSeen) d,
    ];
    if (fresh.isEmpty) return;
    _edits++;
    _snoozeAt = null;
    for (final d in fresh) {
      inboxSeen = d.at.millisecondsSinceEpoch;
      if (_drinks.any((e) => e.at == d.at && e.ml == d.ml)) continue;
      _drinks.add(d);
      _count(d, d.ml);
      _goals.putIfAbsent(_key(d.at), () => goal);
    }
    await _saveDrinks();
  }

  Future<void> syncReminders() async {
    if (!onboarded) return;
    await reminders.apply(
      remindersOn
          ? planReminders(
              now: now,
              startHour: startHour,
              endHour: endHour,
              goalReached: reachedToday,
              snoozeAt: _snoozeAt,
              cups: cups,
            )
          : const [],
    );
  }
}
