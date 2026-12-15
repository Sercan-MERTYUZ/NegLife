import 'package:flutter/material.dart';

import '../background.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/goal_editor.dart';
import '../widgets/section.dart';
import '../widgets/vessel.dart';
import 'home.dart' show editCup;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen(this.store, {super.key});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final blocked = store.remindersOn && !store.notificationsAllowed;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Günlük hedef', style: text.titleMedium),
              const SizedBox(height: 12),
              GoalEditor(store),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bardakların', style: text.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Değiştirmek için dokun. Bildirimde ve widget\'ta da bunlar çıkar.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, (vessel, size)) in const [
                    (Vessel.cup, Size(46, 46)),
                    (Vessel.glass, Size(42, 54)),
                    (Vessel.bottle, Size(46, 66)),
                  ].indexed)
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => editCup(context, store, i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            children: [
                              VesselIcon(vessel, size: size),
                              const SizedBox(height: 8),
                              FittedBox(
                                child: Row(
                                  children: [
                                    Text(
                                      ml(store.cups[i]),
                                      style: text.titleMedium,
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.edit_rounded,
                                      size: 16,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (theme.platform == TargetPlatform.android) ...[
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 44),
                    textStyle: text.labelLarge,
                  ),
                  onPressed: pinWidget,
                  icon: const Icon(Icons.widgets_outlined, size: 20),
                  label: const Text('Ana ekrana widget ekle'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Saat başı hatırlat', style: text.titleMedium),
                subtitle: Text(
                  'Hedefini tamamladığın gün kalan hatırlatmalar susar.',
                  style: text.bodyMedium,
                ),
                value: store.remindersOn,
                onChanged: store.setRemindersOn,
              ),
              if (blocked)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.notifications_off_outlined,
                    color: theme.colorScheme.error,
                  ),
                  title: const Text('Bildirim izni kapalı'),
                  subtitle: const Text('Hatırlatma alabilmek için izin ver.'),
                  trailing: TextButton(
                    onPressed: store.reminders.openSettings,
                    child: const Text('İzin ver'),
                  ),
                ),
              if (store.remindersOn) ...[
                const SizedBox(height: 12),
                HoursEditor(store),
                const SizedBox(height: 20),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 44),
                    textStyle: text.labelLarge,
                  ),
                  onPressed: blocked
                      ? null
                      : () => store.reminders.showTest(store.cups),
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    size: 20,
                  ),
                  label: const Text('Deneme bildirimi gönder'),
                ),
                if (theme.platform == TargetPlatform.android)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      'Hatırlatmalar geç geliyorsa telefonunun pil '
                      'ayarlarından NegLife için kısıtlamayı kaldır.',
                      style: text.bodyMedium,
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Görünüm', style: text.titleMedium),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('Telefon'),
                    ),
                    ButtonSegment(value: ThemeMode.light, label: Text('Açık')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Koyu')),
                  ],
                  selected: {store.themeMode},
                  onSelectionChanged: (s) => store.setThemeMode(s.first),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
