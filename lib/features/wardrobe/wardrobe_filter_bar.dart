import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'color_dot.dart';
import 'wardrobe_controller.dart';
import 'wardrobe_filter_provider.dart';
import 'wardrobe_filter_sheet.dart';

// Copie d'un ensemble sans une valeur
Set<T> _minus<T>(Set<T> set, T value) => {...set}..remove(value);

// Relit les photos déjà enregistrées et recalcule leur couleur
Future<void> _recalculateColors(BuildContext context, WidgetRef ref) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const AlertDialog(
      content: Row(
        children: [
          CircularProgressIndicator(),
          SizedBox(width: 24),
          Expanded(child: Text('Analyse des photos...')),
        ],
      ),
    ),
  );

  try {
    final count = await ref
        .read(wardrobeControllerProvider)
        .recalculateColors();
    if (!context.mounted) return;
    Navigator.pop(context); // ferme la boîte d'attente
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$count couleur(s) mise(s) à jour.')),
    );
  } catch (e) {
    if (!context.mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Erreur : $e')));
  }
}

// Puce d'un filtre actif, avec sa croix pour le retirer
Widget _activeChip({
  required String label,
  required VoidCallback onDeleted,
  Widget? avatar,
}) {
  return Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Chip(
      avatar: avatar,
      label: Text(label),
      onDeleted: onDeleted,
      visualDensity: VisualDensity.compact,
    ),
  );
}

// Barre du haut : bouton Filtres (badge), tri, menu, puces des filtres actifs
class WardrobeFilterBar extends ConsumerWidget {
  const WardrobeFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(filtersProvider);
    final currentSort = ref.watch(sortProvider);
    final notifier = ref.read(filtersProvider.notifier);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 4, 0),
          child: Row(
            children: [
              FilledButton.tonalIcon(
                onPressed: () => showWardrobeFilterSheet(context),
                // Badge : petit compteur des filtres actifs
                icon: Badge(
                  isLabelVisible: filters.isActive,
                  label: Text('${filters.activeCount}'),
                  child: const Icon(Icons.tune),
                ),
                label: const Text('Filtres'),
              ),
              const Spacer(),
              PopupMenuButton<WardrobeSort>(
                icon: const Icon(Icons.sort),
                tooltip: 'Trier',
                initialValue: currentSort,
                onSelected: (sort) =>
                    ref.read(sortProvider.notifier).select(sort),
                itemBuilder: (context) => [
                  for (final sort in WardrobeSort.values)
                    PopupMenuItem(value: sort, child: Text(sort.label)),
                ],
              ),
              PopupMenuButton<String>(
                tooltip: 'Plus d\'options',
                onSelected: (value) {
                  if (value == 'recalculate') _recalculateColors(context, ref);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem<String>(
                    value: 'recalculate',
                    child: Text('Recalculer les couleurs'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (filters.isActive)
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              children: [
                for (final category in filters.categories)
                  _activeChip(
                    label: category,
                    onDeleted: () => notifier.apply(
                      filters.copyWith(
                        categories: _minus(filters.categories, category),
                      ),
                    ),
                  ),
                for (final type in filters.types)
                  _activeChip(
                    label: type,
                    onDeleted: () => notifier.apply(
                      filters.copyWith(types: _minus(filters.types, type)),
                    ),
                  ),
                for (final family in filters.colorFamilies)
                  _activeChip(
                    label: family.label,
                    avatar: ColorDot(color: family.swatch, size: 16),
                    onDeleted: () => notifier.apply(
                      filters.copyWith(
                        colorFamilies: _minus(filters.colorFamilies, family),
                      ),
                    ),
                  ),
                for (final weather in filters.weathers)
                  _activeChip(
                    label: weather.label,
                    avatar: Icon(weather.icon, size: 16),
                    onDeleted: () => notifier.apply(
                      filters.copyWith(
                        weathers: _minus(filters.weathers, weather),
                      ),
                    ),
                  ),
                for (final warmth in filters.warmths)
                  _activeChip(
                    label: warmth.label,
                    onDeleted: () => notifier.apply(
                      filters.copyWith(
                        warmths: _minus(filters.warmths, warmth),
                      ),
                    ),
                  ),
                for (final occasion in filters.occasions)
                  _activeChip(
                    label: occasion.label,
                    avatar: Icon(occasion.icon, size: 16),
                    onDeleted: () => notifier.apply(
                      filters.copyWith(
                        occasions: _minus(filters.occasions, occasion),
                      ),
                    ),
                  ),
                if (filters.onlyFavorites)
                  _activeChip(
                    label: 'Favoris',
                    avatar: const Icon(
                      Icons.favorite,
                      size: 16,
                      color: Colors.red,
                    ),
                    onDeleted: () =>
                        notifier.apply(filters.copyWith(onlyFavorites: false)),
                  ),
                if (filters.onlyIncomplete)
                  _activeChip(
                    label: 'À compléter',
                    avatar: const Icon(Icons.edit_note, size: 16),
                    onDeleted: () =>
                        notifier.apply(filters.copyWith(onlyIncomplete: false)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
