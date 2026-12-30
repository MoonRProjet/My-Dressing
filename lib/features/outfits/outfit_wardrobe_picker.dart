import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../wardrobe/clothing_item.dart';
import '../wardrobe/color_dot.dart';
import '../wardrobe/wardrobe_filter_bar.dart';
import '../wardrobe/wardrobe_filter_provider.dart';
import 'outfit_editor_provider.dart';

// Panneau du bas permettant d'ajouter des vêtements à la tenue en réutilisant
// la barre de filtres et le provider filtré de la garde-robe.
Future<void> showOutfitWardrobePicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _OutfitWardrobePickerSheet(),
  );
}

class _OutfitWardrobePickerSheet extends ConsumerWidget {
  const _OutfitWardrobePickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wardrobeAsync = ref.watch(filteredWardrobeProvider);
    final pieces = ref.watch(outfitEditorProvider).pieces;
    final usedIds = {for (final p in pieces) p.itemId};

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.78,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
              child: Row(
                children: [
                  Text(
                    'Ajouter des vêtements',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Terminer'),
                  ),
                ],
              ),
            ),
            const WardrobeFilterBar(),
            Expanded(
              child: wardrobeAsync.when(
                data: (items) {
                  if (items.isEmpty) {
                    return const Center(
                      child: Text('Aucun vêtement disponible.'),
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 0.75,
                        ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _PickerCard(
                        item: item,
                        alreadyAdded: usedIds.contains(item.id),
                        onTap: () {
                          ref
                              .read(outfitEditorProvider.notifier)
                              .addItem(item.id);
                        },
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erreur : $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerCard extends StatelessWidget {
  final ClothingItem item;
  final bool alreadyAdded;
  final VoidCallback onTap;

  const _PickerCard({
    required this.item,
    required this.alreadyAdded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.hardEdge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: alreadyAdded
              ? BorderSide(color: primary, width: 2)
              : BorderSide.none,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(item.imageUrl),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                  if (alreadyAdded)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: CircleAvatar(
                        radius: 11,
                        backgroundColor: primary,
                        child: const Icon(
                          Icons.check,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.type ?? item.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  if (item.mainColor != null)
                    ColorDot(color: item.mainColor!, size: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
