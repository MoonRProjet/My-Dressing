import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add_clothing_screen.dart';
import 'clothing_detail_screen.dart';
import 'color_dot.dart';
import 'delete_dialog.dart';
import 'wardrobe_filter_bar.dart';
import 'wardrobe_filter_provider.dart';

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
          const WardrobeFilterBar(),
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
