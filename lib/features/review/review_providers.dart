import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/review_repository.dart';
import '../../domain/enums.dart';

/// Melyik feladattal indul a kör: vegyes, csak egy feladattípus, vagy a
/// „nehéz” elemek (vegyes feladatokkal).
enum ReviewMode { mix, cards, build, translate, listen, tricky }

/// A Review fül „Focus” szűrője (szint, címke, gyűjtemény).
class ReviewFocusNotifier extends Notifier<ReviewFocus> {
  @override
  ReviewFocus build() => const ReviewFocus();

  void setLevel(CefrLevel? level) => state = state.copyWith(level: () => level);

  void setTag(int? id, String? name) =>
      state = state.copyWith(tag: () => id == null ? null : (id: id, name: name ?? ''));

  void setCollection(int? id, String? name) =>
      state = state.copyWith(collection: () => id == null ? null : (id: id, name: name ?? ''));

  void clear() => state = const ReviewFocus();
}

final reviewFocusProvider = NotifierProvider<ReviewFocusNotifier, ReviewFocus>(
  ReviewFocusNotifier.new,
);

/// A Focus kiegészítve a beállításokból: a szókártyákból kikapcsolt típusok
/// (pl. csak szavakat akarsz gyakorolni) kimaradnak az ismétlésből. A mondat
/// kivétel: az csak azt dönti el, hogy szókártyaként is előjön-e.
final effectiveReviewFocusProvider = Provider<ReviewFocus>((ref) {
  final focus = ref.watch(reviewFocusProvider);
  final cardTypes = ref.watch(cardTypesProvider);
  return focus.withCardSettings(
    excludedTypes: {
      for (final type in selectableCardTypes)
        if (type != ItemType.sentence && !cardTypes.contains(type)) type,
    },
    sentenceCards: cardTypes.contains(ItemType.sentence),
  );
});

/// Az esedékes elemek a Focus szerint – élőben.
final reviewDueProvider = StreamProvider<DueSummary>((ref) {
  final focus = ref.watch(effectiveReviewFocusProvider);
  return ref.watch(reviewRepositoryProvider).watchDue(focus);
});

/// A „nehéz” elemek a Focus szerint – élőben (esedékességtől függetlenül).
final trickyProvider = StreamProvider<List<DueEntry>>((ref) {
  final focus = ref.watch(effectiveReviewFocusProvider);
  return ref.watch(reviewRepositoryProvider).watchTricky(focus);
});
