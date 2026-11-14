import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add_clothing_screen.dart';
import 'clothing_detail_screen.dart';
import 'color_dot.dart';
import 'delete_dialog.dart';
import 'wardrobe_controller.dart';
import 'wardrobe_filter_provider.dart';
import 'wardrobe_filter_sheet.dart';

// Remplacé par ConsumerWidget pour lire le StreamProvider
class WardrobeScreen extends ConsumerWidget {
  const WardrobeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Liste déjà filtrée et triée selon les choix actifs
    final wardrobeAsync = ref.watch(filteredWardrobeProvider);
    final hasActiveFilter = ref.watch(filtersProvider).isActive;

    return Scaffold(
      body: Column(
        children: [
          const _FilterBar(),
          Expanded(
            child: wardrobeAsync.when(
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      hasActiveFilter
                          ? 'Aucun vêtement ne correspond au filtre.'
                          : 'Ta garde-robe est vide pour le moment.',
                    ),
                  );
                }
                // Affichage sous forme de grille
                return GridView.builder(
                  padding: const EdgeInsets.all(8.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, // 2 éléments par ligne
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.75, // Ratio pour que l'image soit plus haute que le texte
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ClothingDetailScreen(itemId: item.id),
                        ),
                      ),
                      onLongPress: () =>
                          confirmAndDeleteItem(context, ref, item),
                      child: Card(
                        clipBehavior: Clip.hardEdge,
                        elevation: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              // Stack : le cœur se pose par-dessus l'image
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.file(
                                    File(item.imageUrl),
                                    fit: BoxFit.cover,
                                    // Si le fichier local est introuvable (ex: supprimé manuellement)
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Icon(
                                              Icons.broken_image,
                                              size: 50,
                                              color: Colors.grey,
                                            ),
                                  ),
                                  if (item.isFavorite)
                                    const Positioned(
                                      top: 8,
                                      right: 8,
                                      child: CircleAvatar(
                                        radius: 14,
                                        backgroundColor: Colors.white70,
                                        child: Icon(
                                          Icons.favorite,
                                          color: Colors.red,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              // Nom à gauche, pastille de couleur à droite
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.category,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (item.type != null)
                                          Text(
                                            item.type!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (item.mainColor != null)
                                    ColorDot(color: item.mainColor!),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(child: Text('Erreur : $error')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddClothingScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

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
class _FilterBar extends ConsumerWidget {
  const _FilterBar();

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
                    onDeleted: () => notifier.removeCategory(category),
                  ),
                for (final family in filters.colorFamilies)
                  _activeChip(
                    label: family.label,
                    avatar: ColorDot(color: family.swatch, size: 16),
                    onDeleted: () => notifier.removeColorFamily(family),
                  ),
                if (filters.onlyFavorites)
                  _activeChip(
                    label: 'Favoris',
                    avatar: const Icon(
                      Icons.favorite,
                      size: 16,
                      color: Colors.red,
                    ),
                    onDeleted: notifier.clearFavorites,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
