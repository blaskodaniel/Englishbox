/// Szintek az összes XP alapján – felső határ nincs.
///
/// Az n. szintről az (n+1).-re lépéshez `100 + 150 × (n − 1)` XP kell:
/// 1→2: 100, 2→3: 250 … 7→8: 1000 (ahogy a tervben: „Level 7 · 640 / 1000 XP”).
/// Így a szintlépés egyre lassabb: a 10. szinthez ~6 000, a 30.-hoz ~64 000,
/// az 50.-hez ~181 000 XP kell.
class LevelInfo {
  const LevelInfo({required this.level, required this.xpInLevel, required this.xpForNext});

  factory LevelInfo.fromTotalXp(int totalXp) {
    var level = 1;
    var remaining = totalXp < 0 ? 0 : totalXp;
    while (remaining >= xpToAdvance(level)) {
      remaining -= xpToAdvance(level);
      level++;
    }
    return LevelInfo(level: level, xpInLevel: remaining, xpForNext: xpToAdvance(level));
  }

  final int level;

  /// Mennyi XP gyűlt össze a mostani szinten belül.
  final int xpInLevel;

  /// Mennyi XP kell a következő szinthez (a szinten belül).
  final int xpForNext;

  int get xpToGo => xpForNext - xpInLevel;
  double get progress => xpInLevel / xpForNext;

  String get title => titleOf(level);
  String get nextTitle => titleOf(level + 1);

  static int xpToAdvance(int level) => 100 + 150 * (level - 1);

  /// Összesen ennyi XP kell a [level]. szint eléréséhez (1. szint: 0).
  /// Számtani sorozat összege: 100·(n−1) + 75·(n−1)·(n−2).
  static int totalXpFor(int level) {
    final n = level - 1;
    return n <= 0 ? 0 : 100 * n + 75 * n * (n - 1);
  }

  /// Hány saját címe van a szinteknek (utána „Legend II, III…”).
  static int get titleCount => _titles.length;

  /// Szintenként egy cím (1–50).
  static const _titles = [
    'Newcomer', // 1
    'First Words',
    'Note Taker',
    'Box Builder',
    'Sentence Starter',
    'Pattern Spotter',
    'Word Collector',
    'Phrase Hunter',
    'Grammar Tamer',
    'Story Teller', // 10
    'Curious Reader',
    'Daily Learner',
    'Idiom Seeker',
    'Tense Juggler',
    'Small Talker',
    'Card Shuffler',
    'Steady Reviewer',
    'Vocabulary Builder',
    'Phrasal Verb Fan',
    'Confident Speaker', // 20
    'Context Detective',
    'Accent Chaser',
    'Collocation Crafter',
    'Grammar Guardian',
    'Memory Keeper',
    'Fluent Explorer',
    'Sentence Architect',
    'Nuance Noticer',
    'Word Wizard',
    'Idiom Master', // 30
    'Smooth Talker',
    'Story Weaver',
    'Precise Writer',
    'Native-like Listener',
    'Box Champion',
    'Language Athlete',
    'Phrase Virtuoso',
    'Grammar Sage',
    'Word Smith',
    'Eloquent Voice', // 40
    'Polyglot Spirit',
    'Lexicon Keeper',
    'Silver Tongue',
    'Golden Pen',
    'Master of Meaning',
    'Language Hero',
    'Grand Reviewer',
    'Living Dictionary',
    'Englishbox Master',
    'Englishbox Legend', // 50
  ];

  /// Az 50. szint fölött: „Englishbox Legend II”, „III”… a végtelenségig.
  static String titleOf(int level) {
    if (level <= _titles.length) return _titles[(level - 1).clamp(0, _titles.length - 1)];
    return '${_titles.last} ${_roman(level - _titles.length + 1)}';
  }

  static String _roman(int n) {
    const values = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1];
    const symbols = ['M', 'CM', 'D', 'CD', 'C', 'XC', 'L', 'XL', 'X', 'IX', 'V', 'IV', 'I'];
    final buffer = StringBuffer();
    for (var i = 0; i < values.length; i++) {
      while (n >= values[i]) {
        buffer.write(symbols[i]);
        n -= values[i];
      }
    }
    return buffer.toString();
  }
}
