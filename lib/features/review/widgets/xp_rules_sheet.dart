import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../domain/srs.dart';
import '../../../domain/xp.dart';
import 'session_parts.dart' show multiplierLabel;

/// „How XP works” – rövid leírás arról, melyik feladat mikor mennyi XP-t ad.
/// A számok az [XpRules]-ból jönnek, így a szabály változásával együtt frissülnek.
Future<void> showXpRulesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _XpRulesSheet(),
  );
}

class _XpRulesSheet extends StatelessWidget {
  const _XpRulesSheet();

  @override
  Widget build(BuildContext context) {
    final good = XpRules.forReview(ReviewGrade.good);
    final hard = XpRules.forReview(ReviewGrade.hard);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            const Text(
              'How XP works',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            _Section(
              icon: Icons.style_outlined,
              color: AppColors.word,
              title: 'Word cards & free translation',
              subtitle: 'You grade yourself',
              rows: [
                ('Knew it / Correct', '+$good'),
                ('Hard / Almost', '+$hard'),
                ('Forgot / Wrong', '0'),
              ],
            ),
            _Section(
              icon: Icons.view_module_outlined,
              color: AppColors.sentence,
              title: 'Build the sentence, Listen & build, Fill the gap',
              subtitle: 'The app checks your answer',
              rows: [
                ('Right on the first try', '+$good'),
                ('Right after “Try again”', '0'),
                ('“Continue” after a mistake', '0'),
              ],
              note: 'Only a first-try answer counts. A mistake also resets your combo.',
            ),
            _Section(
              icon: Icons.local_fire_department_rounded,
              color: AppColors.streak,
              title: 'Combo',
              subtitle: 'Correct answers in a row',
              rows: [
                ('3rd–4th in a row', multiplierLabel(XpRules.comboMultiplier(3))),
                ('5th and beyond', multiplierLabel(XpRules.comboMultiplier(5))),
              ],
              note: '“Forgot”, “Wrong” or a failed check resets it.',
            ),
            _Section(
              icon: Icons.auto_awesome_rounded,
              color: AppColors.accent,
              title: 'Perfect session',
              subtitle: 'At least ${XpRules.perfectSessionMinItems} items, none forgotten',
              rows: [('Bonus at the end', '+${XpRules.perfectSessionBonus}')],
            ),
            const _Section(
              icon: Icons.block_rounded,
              color: AppColors.textMuted,
              title: 'No XP for',
              rows: [
                ('A forgotten card coming back at the end', '0'),
                ('Tricky items that aren’t due yet (practice only)', '0'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.color,
    required this.title,
    required this.rows,
    this.subtitle,
    this.note,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;

  /// (mikor, mennyi) párok, pl. („Hard / Almost”, „+5”).
  final List<(String, String)> rows;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 10,
            children: [
              Icon(icon, size: 20, color: color),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                  ],
                ),
              ),
            ],
          ),
          for (final (label, value) in rows)
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 14, color: AppColors.textSoft),
                  ),
                ),
                Text(
                  value == '0' ? '0 XP' : value.startsWith('+') ? '$value XP' : value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: value == '0' ? AppColors.textMuted : color,
                  ),
                ),
              ],
            ),
          if (note != null)
            Text(
              note!,
              style: const TextStyle(fontSize: 12, height: 1.4, color: AppColors.textMuted),
            ),
        ],
      ),
    );
  }
}
