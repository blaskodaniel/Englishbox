import 'package:flutter/material.dart';

import '../../../app/format.dart';
import '../../../app/theme.dart';
import '../../../domain/levels.dart';

/// Szint, cím és XP-sáv a következő szintig. Koppintásra: [onTap]
/// (a „Level road” – mind az 50 cím).
class LevelCard extends StatelessWidget {
  const LevelCard({super.key, required this.level, this.onTap});

  final LevelInfo level;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TappablePanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      'LEVEL ${level.level}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      level.title,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Text(
                '${thousands(level.xpInLevel)} / ${thousands(level.xpForNext)} XP',
                style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
            ],
          ),
          ProgressBar(value: level.progress, height: 14),
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                    children: [
                      TextSpan(text: '${thousands(level.xpToGo)} XP to '),
                      TextSpan(
                        text: level.nextTitle,
                        style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              if (onTap != null) const AllTitlesHint(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Lekerekített, keretes panel, ami koppintásra „hullámzik” (InkWell).
/// A háttérszínt a `Material` adja, hogy a hullám látszódjon rajta.
class TappablePanel extends StatelessWidget {
  const TappablePanel({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.panel),
      side: const BorderSide(color: AppColors.border),
    );
    return Material(
      color: AppColors.surface,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(18), child: child),
      ),
    );
  }
}

/// „All titles ›” – jelzi, hogy a kártya megnyitható.
class AllTitlesHint extends StatelessWidget {
  const AllTitlesHint({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'All titles',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.accent),
        ),
        Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.accent),
      ],
    );
  }
}

/// Lekerekített, animált haladásjelző sáv.
class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color = AppColors.accent,
  });

  /// 0–1
  final double value;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: height,
        color: AppColors.border,
        alignment: Alignment.centerLeft,
        // Mint egy CSS `transition: width` – az érték változásakor csúszik.
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0, 1)),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (context, fraction, _) => FractionallySizedBox(
            widthFactor: fraction,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
            ),
          ),
        ),
      ),
    );
  }
}
