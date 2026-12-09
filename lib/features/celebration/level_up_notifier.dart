import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Szintlépés-ünneplés állapota.
///
/// - [pendingLevel]: elértünk egy új szintet, de még nem ünnepeltük meg.
/// - [paused]: épp egy ismétlési kör megy – ilyenkor nem ugrunk fel a kártya
///   közepén, hanem megvárjuk a „Session complete” képernyőt.
class LevelUpState {
  const LevelUpState({this.pendingLevel, this.pauses = 0});

  final int? pendingLevel;

  /// Hány képernyő kérte a szünetet. Számláló, nem bool: a „Review more”
  /// gombnál az új kör előbb szünetel, mint ahogy a régi feloldaná.
  final int pauses;

  bool get paused => pauses > 0;

  /// Most kell megmutatni az ünneplést.
  bool get ready => pendingLevel != null && !paused;
}

class LevelUpNotifier extends Notifier<LevelUpState> {
  @override
  LevelUpState build() => const LevelUpState();

  /// Új szint elérve. Ha több szintet léptél egyszerre, a legmagasabb számít.
  void reached(int level) {
    final current = state.pendingLevel;
    state = LevelUpState(
      pendingLevel: current == null || level > current ? level : current,
      pauses: state.pauses,
    );
  }

  void pause() => state = LevelUpState(pendingLevel: state.pendingLevel, pauses: state.pauses + 1);

  void resume() => state = LevelUpState(
    pendingLevel: state.pendingLevel,
    pauses: state.pauses > 0 ? state.pauses - 1 : 0,
  );

  /// Megmutattuk – törölhető.
  void shown() => state = LevelUpState(pauses: state.pauses);
}

final levelUpProvider = NotifierProvider<LevelUpNotifier, LevelUpState>(LevelUpNotifier.new);
