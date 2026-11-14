import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'clothing_item.dart';
import 'wardrobe_controller.dart';

// Demande confirmation, supprime si accepté. Renvoie true si supprimé.
Future<bool> confirmAndDeleteItem(
  BuildContext context,
  WidgetRef ref,
  ClothingItem item,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Supprimer ce vêtement ?'),
      content: const Text('Cette action est définitive.'),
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

  if (confirmed != true) return false;

  await ref.read(wardrobeControllerProvider).deleteClothingItem(item);
  return true;
}
