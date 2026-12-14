import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'categories_provider.dart';
import 'clothing_attributes.dart';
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

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(wardrobeStreamProvider).value ?? [];
    final config = ref.watch(categoriesProvider);

    // Effectifs affichés à côté de chaque choix
    final categoryCounts = <String, int>{};
    final typeCounts = <String, int>{};
    final familyCounts = <ColorFamily, int>{};
    var incompleteCount = 0;
    for (final item in items) {
      if (item.isIncomplete) incompleteCount++;
      categoryCounts[item.category] = (categoryCounts[item.category] ?? 0) + 1;

      // Sous-catégories : seulement celles des catégories cochées (ou toutes)
      final inSelectedCategory =
          _draft.categories.isEmpty ||
          _draft.categories.contains(item.category);
      if (inSelectedCategory && item.type != null) {
        typeCounts[item.type!] = (typeCounts[item.type!] ?? 0) + 1;
      }

      final family = item.colorFamily;
      if (family != null) {
        familyCounts[family] = (familyCounts[family] ?? 0) + 1;
      }
    }

    // Catégories connues, plus celles des vêtements qui n'y figurent plus
    final categories = [
      ...config.categories,
      ...categoryCounts.keys.where((c) => !config.categories.contains(c)),
    ];
    // Les sous-catégories déjà cochées restent visibles, pour ne jamais
    // laisser un filtre actif caché
    final types = {...typeCounts.keys, ..._draft.types}.toList()..sort();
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
                    const _SectionTitle('Catégorie'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in categories)
                          FilterChip(
                            label: Text(
                              '$category (${categoryCounts[category] ?? 0})',
                            ),
                            selected: _draft.categories.contains(category),
                            onSelected: (_) => setState(
                              () => _draft = _draft.copyWith(
                                categories: toggled(
                                  _draft.categories,
                                  category,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (types.isNotEmpty) ...[
                      const _SectionTitle('Sous-catégorie'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final type in types)
                            FilterChip(
                              label: Text('$type (${typeCounts[type] ?? 0})'),
                              selected: _draft.types.contains(type),
                              onSelected: (_) => setState(
                                () => _draft = _draft.copyWith(
                                  types: toggled(_draft.types, type),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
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
                              onTap: () => setState(
                                () => _draft = _draft.copyWith(
                                  colorFamilies: toggled(
                                    _draft.colorFamilies,
                                    family,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    const _SectionTitle(
                      'Météo',
                      hint: 'Pour la météo, la température et l\'occasion, seuls les vêtements renseignés s\'affichent.',
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final weather in WeatherType.values)
                          FilterChip(
                            avatar: Icon(weather.icon, size: 18),
                            label: Text(weather.label),
                            selected: _draft.weathers.contains(weather),
                            onSelected: (_) => setState(
                              () => _draft = _draft.copyWith(
                                weathers: toggled(_draft.weathers, weather),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const _SectionTitle('Température'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final warmth in Warmth.values)
                          FilterChip(
                            label: Text(warmth.label),
                            selected: _draft.warmths.contains(warmth),
                            onSelected: (_) => setState(
                              () => _draft = _draft.copyWith(
                                warmths: toggled(_draft.warmths, warmth),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const _SectionTitle('Occasion'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final occasion in Occasion.values)
                          FilterChip(
                            avatar: Icon(occasion.icon, size: 18),
                            label: Text(occasion.label),
                            selected: _draft.occasions.contains(occasion),
                            onSelected: (_) => setState(
                              () => _draft = _draft.copyWith(
                                occasions: toggled(_draft.occasions, occasion),
                              ),
                            ),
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
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.edit_note),
                      title: Text('À compléter ($incompleteCount)'),
                      subtitle: const Text(
                        'Sans météo, température ou occasion',
                      ),
                      value: _draft.onlyIncomplete,
                      onChanged: (value) => setState(
                        () => _draft = _draft.copyWith(onlyIncomplete: value),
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
  final String? hint;

  const _SectionTitle(this.text, {this.hint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          if (hint != null)
            Text(
              hint!,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
        ],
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
