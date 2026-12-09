import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../data/providers.dart';
import '../../../widgets/field_label.dart';
import '../../../widgets/select_chip.dart';
import '../../collections/collection_sheet.dart';

/// Az Add/Edit űrlapon: mely gyűjteményekbe kerüljön az elem.
/// „Controlled” komponens (mint Reactben): a kijelölést a szülő tartja,
/// változáskor az [onChanged]-et hívjuk. Mentés csak a „Save” gombbal.
class CollectionsField extends ConsumerWidget {
  const CollectionsField({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.color,
    required this.background,
  });

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collections = ref.watch(collectionsProvider).value ?? const [];

    void toggle(int id) =>
        onChanged(selected.contains(id) ? ({...selected}..remove(id)) : {...selected, id});

    Future<void> createAndSelect() async {
      // Az új gyűjtemény azonnal létrejön, és ki is jelöljük.
      final id = await showCollectionSheet(context);
      if (id != null) onChanged({...selected, id});
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        const FieldLabel('Collections'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final summary in collections)
              SelectChip(
                label: summary.collection.name,
                selected: selected.contains(summary.collection.id),
                onTap: () => toggle(summary.collection.id),
                color: color,
                selectedBackground: background,
              ),
            _NewChip(onTap: createAndSelect),
          ],
        ),
      ],
    );
  }
}

/// „+ New” – ugyanakkora (36 px magas), mint a [SelectChip].
class _NewChip extends StatelessWidget {
  const _NewChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.chip),
      side: const BorderSide(color: AppColors.dashed, width: 2),
    );
    return Material(
      color: Colors.transparent,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.only(left: 8, right: 12),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(Icons.add_rounded, size: 18, color: AppColors.accent),
              Text(
                'New',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
