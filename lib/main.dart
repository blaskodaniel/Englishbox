import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'data/providers.dart';
import 'domain/levels.dart';
import 'features/celebration/level_up_dialog.dart';
import 'features/celebration/level_up_notifier.dart';
import 'services/reminder_service.dart';

void main() {
  runApp(const ProviderScope(child: EnglishboxApp()));
}

class EnglishboxApp extends ConsumerStatefulWidget {
  const EnglishboxApp({super.key});

  @override
  ConsumerState<EnglishboxApp> createState() => _EnglishboxAppState();
}

class _EnglishboxAppState extends ConsumerState<EnglishboxApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Az emlékeztetők újraütemezése, ha változik a beállítás vagy ma már
    // tanultál – mint egy `useEffect` a [reminderPlanProvider] értékére.
    ref.listenManual(reminderPlanProvider, (_, plan) {
      if (plan == null) return;
      ref
          .read(reminderServiceProvider)
          .sync(
            enabled: plan.enabled,
            minutesOfDay: plan.minutes,
            practisedToday: plan.practisedToday,
          );
    }, fireImmediately: true);

    // Szintlépés figyelése: ha az összes XP-ből számolt szint nő, jár az
    // ünneplés. Az első betöltéskor (nincs előző érték) nem ünneplünk.
    ref.listenManual(totalXpProvider, (previous, next) {
      final before = previous?.value;
      final after = next.value;
      if (before == null || after == null || after <= before) return;
      if (!ref.read(gameModeProvider)) return;
      final oldLevel = LevelInfo.fromTotalXp(before).level;
      final newLevel = LevelInfo.fromTotalXp(after).level;
      if (newLevel > oldLevel) ref.read(levelUpProvider.notifier).reached(newLevel);
    });

    // Ha van megünnepelendő szint és épp nem fut kör → jöhet az ablak.
    ref.listenManual(levelUpProvider, (_, state) {
      if (state.ready) _celebrate(state.pendingLevel!);
    });

    // Éjfél után új nap: frissül a „ma”, vele a streak és az emlékeztető is.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(currentDayProvider.notifier).refresh(),
    );
  }

  bool _celebrating = false;

  Future<void> _celebrate(int level) async {
    final context = rootNavigatorKey.currentContext;
    if (_celebrating || context == null) return;
    _celebrating = true;
    ref.read(levelUpProvider.notifier).shown();
    final openRoad = await showLevelUpDialog(context, level: level);
    _celebrating = false;
    if (openRoad == true) appRouter.push('/levels');
    // Ha közben újabb szintet léptél (ritka), az is sorra kerül.
    final state = ref.read(levelUpProvider);
    if (state.ready) _celebrate(state.pendingLevel!);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Englishbox',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: appRouter,
    );
  }
}
