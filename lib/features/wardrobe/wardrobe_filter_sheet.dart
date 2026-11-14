import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'clothing_item.dart';
import 'color_family.dart';
import 'wardrobe_filter_provider.dart';
import 'wardrobe_provider.dart';

// Ouvre la fenêtre de filtres, qui monte depuis le bas de l'écran
Future<void> showWardrobeFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _FilterSheet(),
  );
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  // Brouillon : la grille ne change qu'au clic sur "Afficher"
  late WardrobeFilters _draft;

  @override
  void initState() {
    super.initState();
    _draft = ref.read(filtersProvider);
  }

  void _toggleCategory(String category) {
    final next = {..._draft.categories};
    if (!next.add(category)) next.remove(category);
    setState(() => _draft = _draft.copyWith(categories: next));
  }

  void _toggleFamily(ColorFamily family) {
    final next = {..._draft.colorFamilies};
    if (!next.add(family)) next.remove(family);
    setState(() => _draft = _draft.copyWith(colorFamilies: next));
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(wardrobeStreamProvider).value ?? [];

    // Effectifs affichés à côté de chaque choix
    final categoryCounts = <String, int>{};
    final familyCounts = <ColorFamily, int>{};
    for (final item in items) {
      categoryCounts[item.category] = (categoryCounts[item.category] ?? 0) + 1;
      final family = item.colorFamily;
      if (family != null) {
        familyCounts[family] = (familyCounts[family] ?? 0) + 1;
      }
    }

    // Seules les familles présentes dans la garde-robe sont proposées
    final availableFamilies = ColorFamily.values
        .where(familyCounts.containsKey)
        .toList();

    final resultCount = items.where(_draft.matches).length;
    final plural = resultCount > 1 ? 's' : '';

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
              child: Row(
                children: [
                  Text(
                    'Filtres',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _draft.isActive
                        ? () => setState(() => _draft = const WardrobeFilters())
                        : null,
                    child: const Text('Réinitialiser'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionTitle('Type de vêtement'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in wardrobeCategories)
                          FilterChip(
                            label: Text(
                              '$category (${categoryCounts[category] ?? 0})',
                            ),
                            selected: _draft.categories.contains(category),
                            onSelected: (_) => _toggleCategory(category),
                          ),
                      ],
                    ),
                    const _SectionTitle('Couleur'),
                    if (availableFamilies.isEmpty)
                      const Text('Aucune couleur détectée pour l\'instant.')
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 12,
                        children: [
                          for (final family in availableFamilies)
                            _ColorChoice(
                              family: family,
                              count: familyCounts[family]!,
                              selected: _draft.colorFamilies.contains(family),
                              onTap: () => _toggleFamily(family),
                            ),
                        ],
                      ),
                    const _SectionTitle('Favoris'),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.favorite, color: Colors.red),
                      title: const Text('Favoris uniquement'),
                      value: _draft.onlyFavorites,
                      onChanged: (value) => setState(
                        () => _draft = _draft.copyWith(onlyFavorites: value),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    ref.read(filtersProvider.notifier).apply(_draft);
                    Navigator.pop(context);
                  },
                  child: Text(
                    resultCount == 0
                        ? 'Aucun vêtement'
                        : 'Afficher $resultCount vêtement$plural',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 12),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
    );
  }
}

// Pastille ronde d'une famille de couleur, avec son effectif en dessous
class _ColorChoice extends StatelessWidget {
  final ColorFamily family;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _ColorChoice({
    required this.family,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    // Coche noire sur fond clair, blanche sur fond foncé
    final checkColor = family.swatch.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: family.swatch,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? primary : Colors.grey,
                  width: selected ? 3 : 1,
                ),
              ),
              child: selected
                  ? Icon(Icons.check, size: 20, color: checkColor)
                  : null,
            ),
            const SizedBox(height: 4),
            Text(
              '${family.label} ($count)',
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
