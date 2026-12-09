/// A doboz négy elemtípusa.
enum ItemType { word, phrase, rule, sentence }

/// Szófaj – csak szavaknál.
enum PartOfSpeech { noun, verb, adjective, adverb, conjunction }

/// Kifejezés fajtája – csak kifejezéseknél.
enum PhraseKind { idiom, phrasalVerb, collocation }

/// Közös európai referenciakeret (CEFR) szintjei.
enum CefrLevel {
  a1('Beginner'),
  a2('Elementary'),
  b1('Intermediate'),
  b2('Upper intermediate'),
  c1('Advanced'),
  c2('Proficient');

  const CefrLevel(this.title);

  final String title;

  /// „B2”
  String get label => name.toUpperCase();
}

/// Két elem kapcsolata (szülő → gyerek).
enum LinkRole {
  /// A gyerek egy példamondat a szülőhöz.
  example,

  /// A gyerek egy nyelvtani szabály, amelyhez a szülő kapcsolódik.
  grammar,

  /// A gyerek egy hasonló jelentésű elem.
  similar,
}

/// Ismétlési feladattípusok. Az adatbázisban név szerint tároljuk
/// (`textEnum`), ezért új értéket bárhová fel lehet venni, de átnevezni nem.
enum ReviewTask { wordCard, buildSentence, freeTranslation, listening, cloze }

/// Miért kapott XP-t a felhasználó.
enum XpReason { addItem, addExample, review, quest, badge, perfectSession }

/// Napi küldetések.
enum Quest { addItems, reviewItems, ownExample }

/// Fordítási feladatoknál a válaszadás módja.
enum AnswerMode { wordBank, keyboard, mix }

/// Ismétlésnél a kérdezés iránya: angolból magyarra, magyarból angolra,
/// vagy vegyesen.
enum ReviewDirection {
  mix('Both ways'),
  toHungarian('EN → HU'),
  toEnglish('HU → EN');

  const ReviewDirection(this.label);

  final String label;

  /// A következő irány – a Review fül gombja ezt lépteti körbe.
  ReviewDirection get next => values[(index + 1) % values.length];
}

enum Accent { british, american }

enum SpeechSpeed { slow, normal, fast }
