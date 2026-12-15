import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background.dart';
import 'creatures.dart';
import 'reminders.dart';
import 'screens/aquarium.dart';
import 'screens/history.dart';
import 'screens/home.dart';
import 'screens/onboarding.dart';
import 'screens/settings.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr');
  final reminders = LocalReminders();
  await reminders.init(onNotificationAction);
  final store = AppStore(
    await SharedPreferences.getInstance(),
    reminders,
    publish: publishWidget,
    inbox: readWidgetInbox,
  );
  listenForBackgroundChanges(store.refresh);
  runApp(NegLifeApp(store));
  unawaited(store.refresh());
}

class NegLifeApp extends StatelessWidget {
  const NegLifeApp(this.store, {super.key});
  final AppStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => MaterialApp(
      title: 'NegLife',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: store.themeMode,
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: store.onboarded ? Shell(store) : OnboardingScreen(store),
    ),
  );
}

class Shell extends StatefulWidget {
  const Shell(this.store, {super.key});
  final AppStore store;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  late final AppLifecycleListener _lifecycle;
  late final Timer _timer;
  late DateTime _day = widget.store.today;
  bool _greeting = false;

  /// Yeni kazanılan canlıyı, kayıt widget'tan gelmiş olsa bile, bir kez kutlar.
  Future<void> _greet() async {
    final store = widget.store;
    final best = store.longestStreak;
    if (_greeting || best <= store.greeted) return;
    final fresh = Creature.earned(
      best,
    ).where((c) => c.days > store.greeted).lastOrNull;
    _greeting = true;
    if (fresh != null) {
      // Önce damla düşsün, deniz yükselsin.
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      // Uygulama bu arada kapanırsa kutlama bir sonraki açılışa kalır.
      if (mounted) await showCreature(context, store, fresh, isNew: true);
    }
    await store.markGreeted();
    _greeting = false;
  }

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_greet);
    _lifecycle = AppLifecycleListener(onResume: widget.store.refresh);
    // Tempo yazısını güncel tutar, gece yarısında yeni güne geçer.
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (widget.store.today != _day) {
        _day = widget.store.today;
        widget.store.refresh();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    widget.store.removeListener(_greet);
    _lifecycle.dispose();
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lightIcons =
        _tab == 0 ||
        _tab == 2 ||
        Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion(
      value: lightIcons
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: switch (_tab) {
          // Deniz sahnesi durum çubuğunun arkasına kadar uzanır.
          0 => HomeScreen(widget.store),
          1 => SafeArea(bottom: false, child: HistoryScreen(widget.store)),
          2 => AquariumScreen(widget.store),
          _ => SafeArea(bottom: false, child: SettingsScreen(widget.store)),
        },
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.water_drop_outlined),
              selectedIcon: Icon(Icons.water_drop_rounded),
              label: 'Bugün',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'Geçmiş',
            ),
            NavigationDestination(
              icon: Icon(Icons.sailing_outlined),
              selectedIcon: Icon(Icons.sailing_rounded),
              label: 'Akvaryum',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_rounded),
              label: 'Ayarlar',
            ),
          ],
        ),
      ),
    );
  }
}
