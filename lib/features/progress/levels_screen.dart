import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/format.dart';
import '../../app/theme.dart';
import '../../data/providers.dart';
import '../../domain/levels.dart';
import '../../widgets/screen_header.dart';
import '../today/widgets/level_card.dart' show ProgressBar;

/// „Level road”: mind az 50 cím egy függőleges úton – a már elért címek
/// kipipálva, a mostani kiemelve, a hátralévők halványan, a szükséges XP-vel.
class LevelsScreen extends ConsumerStatefulWidget {
  const LevelsScreen({super.key});

  @override
  ConsumerState<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends ConsumerState<LevelsScreen> {
  /// A mostani szint sora – megnyitáskor odagörgetünk (mint egy
  /// `ref.current.scrollIntoView()` Reactben).
  final _currentKey = GlobalKey();
  bool _scrolled = false;

  void _scrollToCurrent() {
    if (_scrolled) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _currentKey.currentContext;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.35,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalXp = ref.watch(totalXpProvider).value;
    final level = ref.watch(levelProvider);
    final count = LevelInfo.titleCount;
    final unlocked = level.level.clamp(1, count);
    final beyond = level.level > count;

    if (totalXp != null) _scrollToCurrent();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(
              title: 'Level road',
              onLeading: () => context.pop(),
              leadingIcon: Icons.arrow_back_rounded,
              leadingLabel: 'Back',
            ),
            Expanded(
              child: totalXp == null
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Summary(
                            unlocked: unlocked,
                            count: count,
                            totalXp: totalXp,
                            level: level,
                          ),
                          const SizedBox(height: 24),
                          for (var n = 1; n <= count; n++)
                            _RoadStep(
                              key: n == level.level ? _currentKey : null,
                              level: n,
                              current: level,
                              totalXp: totalXp,
                              isFirst: n == 1,
                            ),
                          _EndlessStep(
                            key: beyond ? _currentKey : null,
                            current: level,
                            totalXp: totalXp,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Felső összegzés: hány cím van meg, összes XP.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.unlocked,
    required this.count,
    required this.totalXp,
    required this.level,
  });

  final int unlocked;
  final int count;
  final int totalXp;
  final LevelInfo level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.accentBg, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$unlocked',
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          height: 1,
                          color: AppColors.accent,
                        ),
                      ),
                      TextSpan(
                        text: ' / $count titles',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: _soft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 2,
                children: [
                  Text(
                    '${thousands(totalXp)} XP',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const Text('earned so far', style: TextStyle(fontSize: 12, color: _soft)),
                ],
              ),
            ],
          ),
          ProgressBar(value: unlocked / count, height: 10),
          Text(
            unlocked >= count
                ? 'Every title unlocked. Now the Legend levels never end!'
                : '${count - unlocked} titles still ahead of you.',
            style: const TextStyle(fontSize: 13, color: _soft),
          ),
        ],
      ),
    );
  }
}

const _soft = Color(0xFFD2E5B8);

enum _StepState { passed, current, ahead }

/// Az út egy lépése: bal oldalon a sín a csomóponttal, jobbra a kártya.
class _RoadStep extends StatelessWidget {
  const _RoadStep({
    super.key,
    required this.level,
    required this.current,
    required this.totalXp,
    required this.isFirst,
  });

  final int level;
  final LevelInfo current;
  final int totalXp;
  final bool isFirst;

  /// Minden 10. szint mérföldkő – trófea ikon.
  bool get _milestone => level % 10 == 0;

  @override
  Widget build(BuildContext context) {
    final state = level < current.level
        ? _StepState.passed
        : level == current.level
        ? _StepState.current
        : _StepState.ahead;

    return _RoadRow(
      // A sín a csomópont fölött akkor zöld, ha ide már eljutottunk.
      topColor: isFirst
          ? null
          : (state == _StepState.ahead ? AppColors.borderStrong : AppColors.accent),
      bottomColor: state == _StepState.passed ? AppColors.accent : AppColors.borderStrong,
      node: _Node(level: level, state: state, milestone: _milestone),
      card: _StepCard(
        level: level,
        state: state,
        milestone: _milestone,
        current: current,
        totalXp: totalXp,
      ),
    );
  }
}

/// Sín + csomópont + kártya egy sorban. Az `IntrinsicHeight` miatt a sín
/// pontosan olyan magas, mint a kártya (mint `align-items: stretch`).
class _RoadRow extends StatelessWidget {
  const _RoadRow({
    required this.topColor,
    required this.bottomColor,
    required this.node,
    required this.card,
  });

  final Color? topColor;
  final Color? bottomColor;
  final Widget node;
  final Widget card;

  static const _railWidth = 56.0;
  static const _nodeTop = 14.0;

  @override
  Widget build(BuildContext context) {
    Widget segment(Color? color) => Container(
      width: 4,
      decoration: BoxDecoration(
        color: color ?? Colors.transparent,
        borderRadius: BorderRadius.circular(2),
      ),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _railWidth,
            child: Column(
              children: [
                SizedBox(height: _nodeTop, child: segment(topColor)),
                node,
                Expanded(child: segment(bottomColor)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(padding: const EdgeInsets.only(bottom: 12), child: card),
          ),
        ],
      ),
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({required this.level, required this.state, required this.milestone});

  final int level;
  final _StepState state;
  final bool milestone;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      _StepState.passed => Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, size: 22, color: AppColors.onAccent),
      ),
      _StepState.current => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.accent,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.background, width: 4),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.45),
              blurRadius: 18,
              spreadRadius: 2,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          '$level',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.onAccent,
          ),
        ),
      ),
      _StepState.ahead => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: milestone ? AppColors.streak.withValues(alpha: 0.7) : AppColors.borderStrong,
            width: 2,
          ),
        ),
        alignment: Alignment.center,
        child: milestone
            ? const Icon(Icons.emoji_events_rounded, size: 18, color: AppColors.streak)
            : Text(
                '$level',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
      ),
    };
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.level,
    required this.state,
    required this.milestone,
    required this.current,
    required this.totalXp,
  });

  final int level;
  final _StepState state;
  final bool milestone;
  final LevelInfo current;
  final int totalXp;

  @override
  Widget build(BuildContext context) {
    final title = LevelInfo.titleOf(level);
    final needed = LevelInfo.totalXpFor(level);

    final caption = Text(
      milestone ? 'LEVEL $level · MILESTONE' : 'LEVEL $level',
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: switch (state) {
          _StepState.current => AppColors.accent,
          _ when milestone => AppColors.streak,
          _ => AppColors.textMuted,
        },
      ),
    );

    return switch (state) {
      _StepState.passed => _CardShell(
        color: AppColors.surface,
        border: AppColors.border,
        children: [
          caption,
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              const Text(
                'Unlocked',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
        ],
      ),
      _StepState.current => _CardShell(
        color: AppColors.accentBg,
        border: AppColors.accent,
        borderWidth: 2,
        children: [
          Row(
            children: [
              Expanded(child: caption),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'YOU ARE HERE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppColors.onAccent,
                  ),
                ),
              ),
            ],
          ),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          ProgressBar(value: current.progress, height: 8),
          Text(
            '${thousands(current.xpInLevel)} / ${thousands(current.xpForNext)} XP · '
            '${thousands(current.xpToGo)} to go',
            style: const TextStyle(fontSize: 12, color: _soft),
          ),
        ],
      ),
      _StepState.ahead => _CardShell(
        color: Colors.transparent,
        border: milestone ? AppColors.streak.withValues(alpha: 0.35) : AppColors.border,
        children: [
          caption,
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textSoft,
            ),
          ),
          Text(
            'at ${thousands(needed)} XP · ${thousands(needed - totalXp)} XP to go',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    };
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.color,
    required this.border,
    required this.children,
    this.borderWidth = 1,
  });

  final Color color;
  final Color border;
  final double borderWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: borderWidth),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: children),
    );
  }
}

/// Az út vége: az 50. szint után „Englishbox Legend II, III…” – végtelen.
class _EndlessStep extends StatelessWidget {
  const _EndlessStep({super.key, required this.current, required this.totalXp});

  final LevelInfo current;
  final int totalXp;

  @override
  Widget build(BuildContext context) {
    final beyond = current.level > LevelInfo.titleCount;
    final nextLegend = LevelInfo.titleCount + 1;
    final needed = LevelInfo.totalXpFor(nextLegend);

    return _RoadRow(
      topColor: beyond ? AppColors.accent : AppColors.borderStrong,
      bottomColor: null,
      node: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.accent, AppColors.streak],
          ),
          boxShadow: beyond
              ? [BoxShadow(color: AppColors.streak.withValues(alpha: 0.4), blurRadius: 16)]
              : null,
        ),
        child: const Icon(Icons.all_inclusive_rounded, size: 22, color: AppColors.onAccent),
      ),
      card: _CardShell(
        color: AppColors.surfaceAlt,
        border: beyond ? AppColors.streak : AppColors.border,
        borderWidth: beyond ? 2 : 1,
        children: [
          const Text(
            'BEYOND LEVEL 50',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: AppColors.streak,
            ),
          ),
          Text(
            beyond ? current.title : 'Englishbox Legend II, III, IV…',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          Text(
            beyond
                ? 'Level ${current.level} · ${thousands(current.xpToGo)} XP to '
                      '${current.nextTitle}'
                : 'The road never ends · first at ${thousands(needed)} XP',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
