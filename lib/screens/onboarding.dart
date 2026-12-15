import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../store.dart';
import '../theme.dart';
import '../widgets/goal_editor.dart';
import '../widgets/sea_scene.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen(this.store, {super.key});
  final AppStore store;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;

  static const _titles = [
    'Sen su içtikçe denizin canlansın',
    'Günde ne kadar su içmek istiyorsun?',
    'Hangi saatlerde hatırlatalım?',
  ];

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _step--);
      },
      child: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: Column(
            children: [
              // Deniz her adımda biraz daha yükselir ve kalabalıklaşır.
              Expanded(
                child: SeaScene(
                  progress: const [.45, .7, 1.0][_step],
                  time: store.now,
                ),
              ),
              ColoredBox(
                color: seabed,
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .68,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainer,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_titles[_step], style: text.headlineMedium),
                          const SizedBox(height: 12),
                          switch (_step) {
                            0 => Text(
                              'Her bardakta su yükselir. Balıklar, '
                              'denizanaları, kaplumbağa gelir. Hedefe '
                              'ulaştığında seni bir balina karşılar.',
                              style: text.bodyMedium!.copyWith(fontSize: 17),
                            ),
                            1 => GoalEditor(store),
                            _ => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                HoursEditor(store),
                                const SizedBox(height: 16),
                                Text(
                                  'Birazdan telefonun bildirim izni '
                                  'isteyecek. Hatırlatmalar için gerekli.',
                                  style: text.bodyMedium,
                                ),
                              ],
                            ),
                          },
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _step < 2
                                  ? () => setState(() => _step++)
                                  : store.finishOnboarding,
                              child: Text(_step < 2 ? 'Devam et' : 'Başla'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
