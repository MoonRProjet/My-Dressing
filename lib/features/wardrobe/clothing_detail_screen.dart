import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'color_dot.dart';
import 'delete_dialog.dart';
import 'edit_clothing_screen.dart';
import 'wardrobe_controller.dart';
import 'wardrobe_provider.dart';

class ClothingDetailScreen extends ConsumerWidget {
  final String itemId;

  const ClothingDetailScreen({super.key, required this.itemId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Relit le vêtement dans le flux pour refléter les changements en direct
    final items = ref.watch(wardrobeStreamProvider).value ?? [];
    final item = items.where((i) => i.id == itemId).firstOrNull;

    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(item.type ?? item.category),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Modifier',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EditClothingScreen(item: item),
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              item.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: item.isFavorite ? Colors.red : null,
            ),
            onPressed: () =>
                ref.read(wardrobeControllerProvider).toggleFavorite(item),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final deleted = await confirmAndDeleteItem(context, ref, item);
              // Si supprimé, on quitte la page détail
              if (deleted && context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(item.imageUrl),
                height: 350,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox(
                  height: 350,
                  child: Icon(Icons.broken_image, size: 80, color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _InfoRow(label: 'Catégorie', value: item.category),
            _InfoRow(
              label: 'Sous-catégorie',
              value: item.type ?? 'Non renseignée',
            ),
            // Couleur principale : la teinte exacte et son nom (ex: Bleu marine)
            _InfoRow(
              label: 'Couleur principale',
              value: item.colorShade?.name ?? 'Non détectée',
              dotColor: item.mainColor,
            ),
            // Famille : le groupe utilisé par les filtres (ex: Bleu)
            _InfoRow(
              label: 'Famille',
              value: item.colorFamily?.label ?? 'Non détectée',
            ),
            _InfoRow(
              label: 'Température',
              value: item.warmth?.label ?? 'Non renseignée',
            ),
            _ChipsRow(
              label: 'Météo',
              emptyText: 'Non renseignée',
              chips: [for (final w in item.weathers) (w.icon, w.label)],
            ),
            _ChipsRow(
              label: 'Occasions',
              emptyText: 'Non renseignées',
              chips: [for (final o in item.occasions) (o.icon, o.label)],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? dotColor; // Si présent, une pastille s'affiche avant la valeur

  const _InfoRow({required this.label, required this.value, this.dotColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Text(
            '$label : ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          if (dotColor != null) ...[
            ColorDot(color: dotColor!),
            const SizedBox(width: 8),
          ],
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

// Ligne avec une série de petites puces (icône, texte)
class _ChipsRow extends StatelessWidget {
  final String label;
  final String emptyText;
  final List<(IconData, String)> chips;

  const _ChipsRow({
    required this.label,
    required this.emptyText,
    required this.chips,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label :', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (chips.isEmpty)
            Text(emptyText)
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (icon, text) in chips)
                  Chip(
                    avatar: Icon(icon, size: 16),
                    label: Text(text),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
