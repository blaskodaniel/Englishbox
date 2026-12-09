import 'dart:math' as math;

import '../../data/db.dart';
import '../../data/repositories/review_repository.dart';
import '../../domain/enums.dart';
import '../../domain/mastery.dart';
import '../../domain/review_text.dart';
import '../../domain/srs.dart';
import '../../domain/xp.dart';
import 'review_providers.dart';

/// Egy kártya a körben: melyik elem, milyen feladattal, melyik irányban.
class ReviewCard {
  const ReviewCard({
    required this.item,
    required this.task,
    required this.srs,
    this.toEnglish = false,
    this.tiles = const [],
    this.example,
    this.isRetry = false,
    this.isPractice = false,
    this.gap,
  });

  /// Hiányos mondatnál: a kipontozott rész az [example] mondatban.
  final ClozeGap? gap;

  final Item item;
  final ReviewTask task;

  /// Az ütemezés a kártya feltételekor.
  final SrsState srs;

  /// `true` → a kérdés magyar, a válasz angol (HU → EN).
  final bool toEnglish;

  /// Mondatépítésnél a szócsempék (a válasz szavai + csalik, keverve).
  final List<String> tiles;

  /// Szókártyánál az első példamondat (a hátoldalon).
  final Item? example;

  /// Egy elfelejtett kártya ismétlése a kör végén – ezért már nem jár XP.
  final bool isRetry;

  /// Nem esedékes elem gyakorlása (a „Tricky” körben): nem módosítja az
  /// ütemezést, nem mentjük, és nem jár érte XP.
  final bool isPractice;

  String get prompt => toEnglish ? item.hungarian : item.english;
  String get answer => toEnglish ? item.english : item.hungarian;

  ReviewCard copyWith({ReviewTask? task, SrsState? srs, bool? isRetry}) => ReviewCard(
    item: item,
    task: task ?? this.task,
    srs: srs ?? this.srs,
    toEnglish: toEnglish,
    tiles: tiles,
    example: example,
    isRetry: isRetry ?? this.isRetry,
    isPractice: isPractice,
    gap: gap,
  );
}

/// Egy válasz eredménye – a visszajelző panelhez.
class AnswerOutcome {
  const AnswerOutcome({
    required this.grade,
    required this.next,
    required this.xp,
    required this.before,
    required this.after,
    this.combo = 0,
    this.multiplier = 1,
  });

  /// Hány jó válasz jött egymás után (ezzel együtt); „Forgot” után 0.
  final int combo;

  /// Az XP-re alkalmazott combo-szorzó (1, 1.5 vagy 2).
  final double multiplier;

  final ReviewGrade grade;

  /// Az új ütemezés – ezt mentjük az adatbázisba.
  final SrsState next;
  final int xp;
  final Mastery before;
  final Mastery after;

  bool get movedUp => after.index > before.index;
}

/// Elemenkénti összesítés a körről (a „Session complete” képernyőhöz).
class ItemResult {
  ItemResult(this.item, this.firstMastery, this.firstGrade, {this.practice = false});

  final Item item;
  final Mastery firstMastery;
  final ReviewGrade firstGrade;

  /// Csak gyakorlás volt (nem esedékes elem) – a hibátlan körbe nem számít.
  final bool practice;
  late Mastery lastMastery;
  bool forgotten = false;

  bool get movedUp => lastMastery.index > firstMastery.index;
}

/// Egy ismétlési kör állapota – tiszta Dart, mint egy `useReducer` reducer +
/// állapot egyben. A képernyő hívja az [answer] / [advance] metódusokat,
/// aztán `setState`-tel újrarajzol.
class ReviewSession {
  ReviewSession(List<ReviewCard> cards) : _queue = [...cards];

  final List<ReviewCard> _queue;
  final DateTime startedAt = DateTime.now();
  final Map<int, ItemResult> _results = {};
  int _index = 0;
  int xp = 0;

  /// Egymás utáni jó válaszok száma, és a kör legjobbja.
  int combo = 0;
  int bestCombo = 0;

  /// A hibátlan kör bónusza, ha már jóváírtuk (különben 0).
  int perfectBonus = 0;

  ReviewCard? get current => _index < _queue.length ? _queue[_index] : null;
  bool get isDone => current == null;
  int get position => _index;
  int get total => _queue.length;
  double get progress => total == 0 ? 1 : _index / total;

  /// Értékeli az aktuális kártyát. A léptetés külön ([advance]), hogy a
  /// visszajelző panel közben még az aktuális kártyát mutathassa.
  ///
  /// [firstTry] `false`, ha a válasz előtt már volt hibás próbálkozás
  /// (mondatépítésnél „Try again” után): ilyenkor nem jár XP, és a combo sem nő –
  /// mint a Duolingóban, csak az elsőre hibátlan válasz számít.
  AnswerOutcome answer(ReviewGrade grade, DateTime now, {bool firstTry = true}) {
    final card = current!;
    // Gyakorlásnál az ütemezés marad, ahogy volt.
    final next = card.isPractice ? card.srs : Srs.schedule(card.srs, grade, now);

    // Combo: minden elsőre jó (vagy „Hard”) válasz növeli; a „Forgot” és a
    // korábbi hiba után sikerült válasz lenullázza.
    if (grade == ReviewGrade.forgot || !firstTry) {
      combo = 0;
    } else {
      combo++;
      bestCombo = math.max(bestCombo, combo);
    }
    final multiplier = XpRules.comboMultiplier(combo);
    final gained = card.isRetry || card.isPractice || !firstTry
        ? 0
        : (XpRules.forReview(grade) * multiplier).round();
    xp += gained;

    final result = _results.putIfAbsent(
      card.item.id,
      () => ItemResult(card.item, card.srs.mastery, grade, practice: card.isPractice),
    );
    result.lastMastery = next.mastery;
    if (grade == ReviewGrade.forgot) {
      result.forgotten = true;
      // Az elfelejtett kártya a kör végén még egyszer előjön.
      if (!card.isRetry) _queue.add(card.copyWith(srs: next, isRetry: true));
    }

    return AnswerOutcome(
      grade: grade,
      next: next,
      xp: gained,
      before: card.srs.mastery,
      after: next.mastery,
      combo: combo,
      multiplier: multiplier,
    );
  }

  /// Hibás próbálkozás (pl. rossz mondat a „Check” után): a combo azonnal
  /// lenullázódik, még mielőtt a kártyát értékelnénk.
  void registerMistake() => combo = 0;

  void advance() {
    if (_index < _queue.length) _index++;
  }

  /// Az aktuális kártya más feladattal (pl. „Use keyboard” → szabad fordítás).
  void switchTask(ReviewTask task) => _queue[_index] = _queue[_index].copyWith(task: task);

  // ------------------------------------------------------------ összesítés

  int get reviewedCount => _results.length;

  /// Első próbálkozásra tudott elemek aránya.
  double get accuracy => _results.isEmpty
      ? 0
      : _results.values.where((r) => r.firstGrade != ReviewGrade.forgot).length / _results.length;

  List<ItemResult> get movedUp => _results.values.where((r) => r.movedUp).toList();

  int get forgottenCount => _results.values.where((r) => r.forgotten).length;

  /// Hibátlan kör: elég (esedékes, nem csak gyakorolt) elem, és egyiket sem
  /// felejtetted el. A gyakorlás nem számít bele, különben a „Tricky” kört
  /// újra és újra lefuttatva lehetne bónuszt „farmolni”.
  bool get isPerfect =>
      _results.values.where((r) => !r.practice).length >= XpRules.perfectSessionMinItems &&
      forgottenCount == 0;

  /// A bónusz egyszeri jóváírása: visszaadja az összeget (0, ha nem jár,
  /// vagy már megkaptad).
  int claimPerfectBonus() {
    if (!isDone || !isPerfect || perfectBonus > 0) return 0;
    perfectBonus = XpRules.perfectSessionBonus;
    return perfectBonus;
  }

  Duration get elapsed => DateTime.now().difference(startedAt);
}

// ------------------------------------------------------------- kör összeállítása

/// A módnak megfelelő esedékes elemek, legfeljebb [limit] darab.
List<DueEntry> selectEntries(DueSummary due, ReviewMode mode, int limit) {
  final entries = switch (mode) {
    ReviewMode.mix => due.entries,
    ReviewMode.cards => due.cardEntries,
    ReviewMode.build || ReviewMode.translate => due.sentenceEntries,
    ReviewMode.listen => due.listenEntries,
    // Az esedékesek közül a nehezek. A „Tricky” kör maga nem esedékes nehéz
    // elemeket is felvesz (lásd `trickyProvider`).
    ReviewMode.tricky => due.entries.where((e) => e.srs.isTricky),
  };
  return entries.take(limit).toList();
}

/// Becsült idő percben: kártya ~20 mp, mondat ~40 mp.
int estimateMinutes(Iterable<DueEntry> entries) {
  final seconds = entries.fold<int>(0, (sum, e) => sum + (e.isTranslatable ? 40 : 20));
  return math.max(1, (seconds / 60).ceil());
}

/// A kiválasztott elemekből kártyák, keverve.
List<ReviewCard> buildCards(
  List<DueEntry> entries, {
  required ReviewMode mode,
  required AnswerMode answerMode,
  required Map<int, List<Item>> examples,
  required List<String> englishPool,
  required List<String> hungarianPool,
  ReviewDirection cardsDirection = ReviewDirection.mix,
  ReviewDirection buildDirection = ReviewDirection.mix,
  math.Random? random,
}) {
  final rnd = random ?? math.Random();

  /// HU → EN legyen-e a kártya. Vegyesnél [mixChance] eséllyel.
  bool toEnglishFor(ReviewDirection direction, double mixChance) => switch (direction) {
    ReviewDirection.toEnglish => true,
    ReviewDirection.toHungarian => false,
    ReviewDirection.mix => rnd.nextDouble() < mixChance,
  };

  // Az irányválasztás csak a saját körére érvényes; a Quick mix vegyes marad.
  final wordCardDirection = mode == ReviewMode.cards ? cardsDirection : ReviewDirection.mix;
  final sentenceDirection = mode == ReviewMode.build ? buildDirection : ReviewDirection.mix;
  List<String> words(List<String> sentences) => [for (final s in sentences) ...tokenize(s)];
  final enWords = words(englishPool);
  final huWords = words(hungarianPool);

  ReviewCard sentenceCard(DueEntry e, ReviewTask task) {
    if (task == ReviewTask.freeTranslation) {
      // Alapból magyarról angolra; a „Build” körben a túl rövid/hosszú mondat
      // is ide esik – ott a választott irány érvényes.
      final toEnglish = toEnglishFor(sentenceDirection, 1);
      return ReviewCard(
        item: e.item,
        task: task,
        srs: e.srs,
        toEnglish: toEnglish,
        isPractice: !e.isDue,
      );
    }
    // Mondatépítés: vegyesen többnyire magyarról angolra, néha fordítva.
    final toEnglish = toEnglishFor(sentenceDirection, 0.7);
    final target = toEnglish ? e.item.english : e.item.hungarian;
    return ReviewCard(
      item: e.item,
      task: task,
      srs: e.srs,
      toEnglish: toEnglish,
      tiles: buildTiles(target, distractorPool: toEnglish ? enWords : huWords, random: rnd),
      isPractice: !e.isDue,
    );
  }

  bool fitsBank(DueEntry e) {
    final n = math.max(tokenize(e.item.english).length, tokenize(e.item.hungarian).length);
    return n >= 2 && n <= 14;
  }

  ReviewTask sentenceTask(DueEntry e) {
    final build = fitsBank(e) ? ReviewTask.buildSentence : ReviewTask.freeTranslation;
    return switch (mode) {
      ReviewMode.build => build,
      ReviewMode.translate => ReviewTask.freeTranslation,
      _ => switch (answerMode) {
        AnswerMode.wordBank => build,
        AnswerMode.keyboard => ReviewTask.freeTranslation,
        AnswerMode.mix => rnd.nextBool() ? build : ReviewTask.freeTranslation,
      },
    };
  }

  /// Hallás után: az angol mondatot hallod, angol csempékből rakod össze.
  /// A `toEnglish: true` miatt a válasz ([ReviewCard.answer]) az angol mondat.
  ReviewCard listeningCard(DueEntry e) => ReviewCard(
    item: e.item,
    task: ReviewTask.listening,
    srs: e.srs,
    toEnglish: true,
    tiles: buildTiles(e.item.english, distractorPool: enWords, random: rnd),
    isPractice: !e.isDue,
  );

  /// Hiányos mondat: csak vegyes körben, szóhoz/kifejezéshez, ha van olyan
  /// példamondata, amiben megtaláljuk, és van magyar segítség (a szó jelentése
  /// vagy a mondat fordítása). Ilyenkor fele eséllyel ez lesz a feladat.
  ReviewCard? clozeCard(DueEntry e) {
    if (mode != ReviewMode.mix && mode != ReviewMode.tricky) return null;
    if (e.item.type != ItemType.word && e.item.type != ItemType.phrase) return null;
    for (final example in examples[e.item.id] ?? const <Item>[]) {
      final gap = findGap(example.english, e.item.english);
      final hasHint = e.item.hungarian.trim().isNotEmpty || example.hungarian.trim().isNotEmpty;
      if (gap == null || !hasHint) continue;
      if (!rnd.nextBool()) return null;
      return ReviewCard(
        item: e.item,
        task: ReviewTask.cloze,
        srs: e.srs,
        toEnglish: true,
        example: example,
        gap: gap,
        isPractice: !e.isDue,
      );
    }
    return null;
  }

  final cards = [
    for (final e in entries)
      if (mode == ReviewMode.listen)
        listeningCard(e)
      else if (clozeCard(e) case final cloze?)
        cloze
      // A „Word cards” körben a mondat is szókártya (ha a beállítás beengedte).
      else if (e.isTranslatable && mode != ReviewMode.cards)
        sentenceCard(e, sentenceTask(e))
      else
        ReviewCard(
          item: e.item,
          task: ReviewTask.wordCard,
          srs: e.srs,
          // Szavak/kifejezések/mondatok vegyesen néha fordítva: magyarból
          // kell felidézni az angolt. Magyar jelentés nélkül (és a nyelvtannál)
          // csak angolról lehet kérdezni.
          toEnglish:
              e.item.hungarian.trim().isNotEmpty &&
              e.item.type != ItemType.rule &&
              toEnglishFor(wordCardDirection, 0.3),
          example: examples[e.item.id]?.first,
          isPractice: !e.isDue,
        ),
  ];
  return cards..shuffle(rnd);
}
