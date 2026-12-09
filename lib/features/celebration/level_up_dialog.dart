import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../domain/levels.dart';
import '../../widgets/chunky_button.dart';

/// Teljes képernyős „Level up!” ünneplés konfettivel.
/// Visszatér `true`-val, ha a felhasználó a „Level road”-ot akarja megnézni.
Future<bool?> showLevelUpDialog(BuildContext context, {required int level}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.82),
    transitionDuration: const Duration(milliseconds: 450),
    pageBuilder: (_, _, _) => _LevelUpView(level: level),
    // Belépéskor „kiugrik” (rugalmas nagyítás) és beúszik.
    transitionBuilder: (_, animation, _, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
        child: child,
      ),
    ),
  );
}

class _LevelUpView extends StatefulWidget {
  const _LevelUpView({required this.level});

  final int level;

  @override
  State<_LevelUpView> createState() => _LevelUpViewState();
}

class _LevelUpViewState extends State<_LevelUpView> with TickerProviderStateMixin {
  /// A konfetti egy 3,5 mp-es animáció; a [_glow] végtelenül „lélegzik”.
  late final _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3500),
  )..forward();
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat(reverse: true);
  late final _pieces = _Confetto.burst(90, math.Random());

  @override
  void dispose() {
    _confetti.dispose();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.level;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // A konfetti a tartalom mögött – nem fogja meg a koppintásokat.
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _confetti,
              builder: (_, _) => CustomPaint(painter: _ConfettiPainter(_pieces, _confetti.value)),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'LEVEL UP!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 4,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: AnimatedBuilder(
                      animation: _glow,
                      builder: (_, child) => Container(
                        width: 148,
                        height: 148,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(44),
                          boxShadow: [
                            const BoxShadow(color: AppColors.accentShadow, offset: Offset(0, 8)),
                            BoxShadow(
                              color: AppColors.accent.withValues(alpha: 0.25 + 0.3 * _glow.value),
                              blurRadius: 30 + 20 * _glow.value,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: child,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'LVL',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                              color: AppColors.onAccent,
                            ),
                          ),
                          Text(
                            '$level',
                            style: const TextStyle(
                              fontSize: 64,
                              fontWeight: FontWeight.w800,
                              height: 1,
                              color: AppColors.onAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'New title unlocked',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    LevelInfo.titleOf(level),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  Text.rich(
                    textAlign: TextAlign.center,
                    TextSpan(
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                      children: [
                        const TextSpan(text: 'Next up: '),
                        TextSpan(
                          text: LevelInfo.titleOf(level + 1),
                          style: const TextStyle(
                            color: AppColors.textSoft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(text: ' · ${LevelInfo.xpToAdvance(level)} XP'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  ChunkyButton(
                    label: 'Awesome!',
                    icon: Icons.celebration_rounded,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text(
                      'See the level road',
                      style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.accent),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Egy konfettidarab: a képernyő tetejéről indul, oldalra libeg, forog.
class _Confetto {
  _Confetto({
    required this.x,
    required this.delay,
    required this.speed,
    required this.drift,
    required this.spin,
    required this.size,
    required this.color,
    required this.round,
  });

  /// Véletlen „robbanás” a megadott darabszámmal.
  static List<_Confetto> burst(int count, math.Random rnd) => [
    for (var i = 0; i < count; i++)
      _Confetto(
        x: rnd.nextDouble(),
        delay: rnd.nextDouble() * 0.35,
        speed: 0.7 + rnd.nextDouble() * 0.6,
        drift: (rnd.nextDouble() - 0.5) * 0.25,
        spin: (rnd.nextDouble() - 0.5) * 14,
        size: 6 + rnd.nextDouble() * 7,
        color: _colors[rnd.nextInt(_colors.length)],
        round: rnd.nextDouble() < 0.3,
      ),
  ];

  static const _colors = [
    AppColors.accent,
    AppColors.streak,
    AppColors.word,
    AppColors.phrase,
    AppColors.rule,
    AppColors.sentence,
  ];

  /// 0–1: vízszintes kezdőhely a szélesség arányában.
  final double x;

  /// 0–0.35: mikor indul az animáción belül.
  final double delay;
  final double speed;
  final double drift;
  final double spin;
  final double size;
  final Color color;
  final bool round;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t);

  final List<_Confetto> pieces;

  /// Az animáció állása (0–1).
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in pieces) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      // Esés (gyorsulva), közben szinuszos libegés oldalra.
      final y = -20 + (size.height + 40) * local * local * p.speed;
      final x =
          size.width * (p.x + p.drift * local) + math.sin(local * math.pi * 4 + p.x * 10) * 12;
      // A végén elhalványul.
      final opacity = local > 0.8 ? (1 - local) / 0.2 : 1.0;
      paint.color = p.color.withValues(alpha: opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * local);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2.4, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
