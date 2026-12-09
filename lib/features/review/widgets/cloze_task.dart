import 'package:flutter/material.dart';

import '../../../app/labels.dart';
import '../../../app/theme.dart';
import '../../../domain/review_text.dart';
import '../../../domain/srs.dart';
import '../../../widgets/chunky_button.dart';
import '../review_session.dart';
import 'build_sentence_task.dart' show FeedbackPanel;
import 'session_parts.dart';

/// Hiányos mondat: a példamondatból kimarad a szó, a magyar jelentés alapján
/// be kell írni. Az app maga ellenőriz (kis-/nagybetű és írásjel nem számít).
/// Mint a mondatépítésnél: csak az elsőre jó válasz ad XP-t, hiba után
/// „Try again” vagy „Continue” (= elfelejtettem).
class ClozeTask extends StatefulWidget {
  const ClozeTask({
    super.key,
    required this.card,
    required this.onGrade,
    required this.onMistake,
    required this.onNext,
    required this.onSpeak,
    this.showXp = true,
  });

  final ReviewCard card;

  /// `firstTry: false` → volt már hibás próbálkozás, nem jár XP.
  final AnswerOutcome Function(ReviewGrade grade, {bool firstTry}) onGrade;
  final VoidCallback onMistake;
  final VoidCallback onNext;
  final ValueChanged<String> onSpeak;
  final bool showXp;

  @override
  State<ClozeTask> createState() => _ClozeTaskState();
}

enum _Phase { typing, correct, wrong }

class _ClozeTaskState extends State<ClozeTask> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  _Phase _phase = _Phase.typing;
  bool _retried = false;
  AnswerOutcome? _outcome;

  ClozeGap get _gap => widget.card.gap!;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _check() {
    final input = _controller.text;
    if (input.trim().isEmpty) return;
    // A mondatbeli alak („walked”) és az alapalak („walk”) is elfogadható.
    final ok = sameSentence(input, _gap.answer) || sameSentence(input, widget.card.item.english);
    if (ok) {
      final outcome = widget.onGrade(
        _retried ? ReviewGrade.hard : ReviewGrade.good,
        firstTry: !_retried,
      );
      setState(() {
        _outcome = outcome;
        _phase = _Phase.correct;
      });
      // Jó válasz után meghallod az egész mondatot.
      widget.onSpeak(widget.card.example!.english);
    } else {
      widget.onMistake();
      setState(() => _phase = _Phase.wrong);
    }
  }

  void _retry() {
    setState(() {
      _controller.clear();
      _retried = true;
      _phase = _Phase.typing;
    });
    _focus.requestFocus();
  }

  void _giveUp() {
    widget.onGrade(ReviewGrade.forgot);
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final item = card.item;
    final example = card.example!;
    final color = item.type.color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 18,
              children: [
                TaskLabel(label: 'Fill the gap', color: color),
                if (item.hungarian.trim().isNotEmpty)
                  PromptBubble(
                    code: 'HU',
                    text: item.hungarian.trim(),
                    color: color,
                    background: item.type.background,
                  ),
                _Sentence(
                  gap: _gap,
                  // Gépelés közben a beírt szöveg látszik a hiány helyén.
                  // A `ListenableBuilder` csak ezt a részt rajzolja újra.
                  filled: _phase == _Phase.correct ? _gap.answer : null,
                  controller: _controller,
                  color: _phase == _Phase.wrong ? AppColors.wrong : color,
                ),
                if (example.hungarian.trim().isNotEmpty)
                  Text(
                    example.hungarian.trim(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      fontStyle: FontStyle.italic,
                      color: AppColors.textMuted,
                    ),
                  ),
                TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: true,
                  readOnly: _phase != _Phase.typing,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _phase == _Phase.typing ? _check() : null,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Type the missing English word',
                    enabledBorder: _border(color),
                    focusedBorder: _border(color),
                  ),
                ),
              ],
            ),
          ),
        ),
        switch (_phase) {
          _Phase.typing => Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            // A gomb a szöveg változásával kapcsol be/ki.
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => ChunkyButton(
                label: 'Check',
                onPressed: _controller.text.trim().isEmpty ? null : _check,
              ),
            ),
          ),
          _Phase.correct => FeedbackPanel.correct(
            outcome: _outcome!,
            itemName: item.english,
            showXp: widget.showXp,
            onContinue: widget.onNext,
          ),
          _Phase.wrong => FeedbackPanel.wrong(
            correctAnswer: _gap.answer,
            onRetry: _retry,
            onContinue: _giveUp,
          ),
        },
      ],
    );
  }

  static OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: color, width: 2),
  );
}

/// A példamondat a hiánnyal: „I need to [_____] a table.”
class _Sentence extends StatelessWidget {
  const _Sentence({
    required this.gap,
    required this.filled,
    required this.controller,
    required this.color,
  });

  final ClozeGap gap;

  /// Ha meg van adva (jó válasz után), ez kerül a hiány helyére.
  final String? filled;
  final TextEditingController controller;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final typed = controller.text.trim();
          final text = filled ?? (typed.isEmpty ? ' ' * 8 : typed);
          return Text.rich(
            TextSpan(
              children: [
                TextSpan(text: gap.before),
                TextSpan(
                  text: text,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    decoration: TextDecoration.underline,
                    decorationColor: color,
                    decorationThickness: 2,
                  ),
                ),
                TextSpan(text: gap.after),
              ],
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, height: 1.6),
          );
        },
      ),
    );
  }
}
