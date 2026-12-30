import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'outfit.dart';
import 'outfit_controller.dart';
import 'outfit_editor_screen.dart';
import 'outfits_provider.dart';

class OutfitsScreen extends ConsumerWidget {
  const OutfitsScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Outfit outfit,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Supprimer « ${outfit.name} » ?'),
        content: const Text(
          'La tenue sera supprimée. Tes vêtements restent dans la garde-robe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(outfitControllerProvider).deleteOutfit(outfit);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outfitsAsync = ref.watch(outfitsStreamProvider);

    return Scaffold(
      body: outfitsAsync.when(
        data: (outfits) {
          if (outfits.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aucune tenue pour le moment.\nAppuie sur + pour composer ta première tenue.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.75,
            ),
            itemCount: outfits.length,
            itemBuilder: (context, index) {
              final outfit = outfits[index];
              final preview = outfit.previewPath;
              final count = outfit.pieces.length;
              final plural = count > 1 ? 's' : '';

              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OutfitEditorScreen(initialOutfit: outfit),
                  ),
                ),
                onLongPress: () => _confirmDelete(context, ref, outfit),
                child: Card(
                  clipBehavior: Clip.hardEdge,
                  elevation: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Container(
                          color: const Color(0xFFF6F6F6),
                          child: preview != null && preview.isNotEmpty
                              ? Image.file(
                                  File(preview),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.style,
                                    size: 48,
                                    color: Colors.grey,
                                  ),
                                )
                              : const Icon(
                                  Icons.style,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              outfit.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(
                                  '$count pièce$plural',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                const Spacer(),
                                if (outfit.warmth != null)
                                  Text(
                                    outfit.warmth!.label,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                              ],
                            ),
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
        error: (e, _) => Center(child: Text('Erreur : $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OutfitEditorScreen()),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}
