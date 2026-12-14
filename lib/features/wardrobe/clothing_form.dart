import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'categories_provider.dart';
import 'clothing_attributes.dart';
import 'clothing_item.dart';
import 'wardrobe_provider.dart';

// Ce que le formulaire modifie. Objet immuable : chaque changement en crée un nouveau.
class ClothingFormData {
  final String category;
  final String? type;
  final Set<WeatherType> weathers;
  final Warmth? warmth;
  final Set<Occasion> occasions;

  const ClothingFormData({
    required this.category,
    this.type,
    this.weathers = const {},
    this.warmth,
    this.occasions = const {},
  });

  factory ClothingFormData.fromItem(ClothingItem item) => ClothingFormData(
    category: item.category,
    type: item.type,
    weathers: item.weathers,
    warmth: item.warmth,
    occasions: item.occasions,
  );

  // Changer de catégorie réinitialise la sous-catégorie
  ClothingFormData withCategory(String value) => ClothingFormData(
    category: value,
    weathers: weathers,
    warmth: warmth,
    occasions: occasions,
  );

  ClothingFormData withType(String? value) => ClothingFormData(
    category: category,
    type: value,
    weathers: weathers,
    warmth: warmth,
    occasions: occasions,
  );

  ClothingFormData withWeathers(Set<WeatherType> value) => ClothingFormData(
    category: category,
    type: type,
    weathers: value,
    warmth: warmth,
    occasions: occasions,
  );

  ClothingFormData withWarmth(Warmth? value) => ClothingFormData(
    category: category,
    type: type,
    weathers: weathers,
    warmth: value,
    occasions: occasions,
  );

  ClothingFormData withOccasions(Set<Occasion> value) => ClothingFormData(
    category: category,
    type: type,
    weathers: weathers,
    warmth: warmth,
    occasions: value,
  );
}

class ClothingForm extends ConsumerWidget {
  final ClothingFormData data;
  final ValueChanged<ClothingFormData> onChanged;

  const ClothingForm({super.key, required this.data, required this.onChanged});

  bool _exists(String name, List<String> list) =>
      list.any((e) => e.toLowerCase() == name.toLowerCase());

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String content,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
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
    return result == true;
  }

  Future<void> _addCategory(
    BuildContext context,
    WidgetRef ref,
    List<String> existing,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _NameDialog(title: 'Nouvelle catégorie'),
    );
    if (name == null || name.isEmpty || !context.mounted) return;
    if (_exists(name, existing)) {
      _snack(context, '« $name » existe déjà.');
      return;
    }
    await ref.read(categoriesControllerProvider).addCategory(name);
    if (!context.mounted) return;
    onChanged(data.withCategory(name));
  }

  Future<void> _removeCategory(
    BuildContext context,
    WidgetRef ref,
    String category,
    int usedBy,
  ) async {
    if (usedBy > 0) {
      _snack(
        context,
        'Impossible : $usedBy vêtement(s) utilisent « $category ».',
      );
      return;
    }
    final ok = await _confirm(
      context,
      'Supprimer « $category » ?',
      'Ses sous-catégories ajoutées seront supprimées aussi.',
    );
    if (!ok || !context.mounted) return;
    await ref.read(categoriesControllerProvider).removeCategory(category);
    if (!context.mounted) return;
    if (data.category == category) {
      onChanged(data.withCategory(defaultCategoryTree.keys.first));
    }
  }

  Future<void> _addSubcategory(
    BuildContext context,
    WidgetRef ref,
    List<String> existing,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) =>
          _NameDialog(title: 'Nouvelle sous-catégorie (${data.category})'),
    );
    if (name == null || name.isEmpty || !context.mounted) return;
    if (_exists(name, existing)) {
      _snack(context, '« $name » existe déjà.');
      return;
    }
    await ref
        .read(categoriesControllerProvider)
        .addSubcategory(data.category, name);
    if (!context.mounted) return;
    onChanged(data.withType(name));
  }

  Future<void> _removeSubcategory(
    BuildContext context,
    WidgetRef ref,
    String sub,
  ) async {
    final ok = await _confirm(
      context,
      'Supprimer « $sub » ?',
      'Les vêtements déjà classés ici gardent ce texte.',
    );
    if (!ok || !context.mounted) return;
    await ref
        .read(categoriesControllerProvider)
        .removeSubcategory(data.category, sub);
    if (!context.mounted) return;
    if (data.type == sub) onChanged(data.withType(null));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(categoriesProvider);
    final items = ref.watch(wardrobeStreamProvider).value ?? [];

    // On garde visibles la catégorie et la sous-catégorie actuelles,
    // même si elles ne figurent plus dans les listes (anciens textes libres)
    final categories = [
      ...config.categories,
      if (!config.categories.contains(data.category)) data.category,
    ];
    final subcategories = config.subcategoriesOf(data.category);
    final shownSubs = [
      ...subcategories,
      if (data.type != null && !subcategories.contains(data.type)) data.type!,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Label('Catégorie'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in categories)
              _ManageableChip(
                label: category,
                selected: data.category == category,
                onSelected: (_) {
                  if (data.category != category) {
                    onChanged(data.withCategory(category));
                  }
                },
                onLongPress: config.isCustomCategory(category)
                    ? () => _removeCategory(
                        context,
                        ref,
                        category,
                        items.where((i) => i.category == category).length,
                      )
                    : null,
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Nouvelle'),
              onPressed: () => _addCategory(context, ref, categories),
            ),
          ],
        ),
        const _Label('Sous-catégorie'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sub in shownSubs)
              _ManageableChip(
                label: sub,
                selected: data.type == sub,
                // Retaper la sous-catégorie choisie la désélectionne
                onSelected: (selected) =>
                    onChanged(data.withType(selected ? sub : null)),
                onLongPress: config.isCustomSubcategory(data.category, sub)
                    ? () => _removeSubcategory(context, ref, sub)
                    : null,
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Ajouter'),
              onPressed: () => _addSubcategory(context, ref, shownSubs),
            ),
          ],
        ),
        if (config.hasCustom)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Appui long sur un élément que tu as ajouté pour le supprimer.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        const _Label('Météo', hint: 'Plusieurs choix possibles.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final weather in WeatherType.values)
              FilterChip(
                avatar: Icon(weather.icon, size: 18),
                label: Text(weather.label),
                selected: data.weathers.contains(weather),
                onSelected: (_) => onChanged(
                  data.withWeathers(toggled(data.weathers, weather)),
                ),
              ),
          ],
        ),
        const _Label(
          'Température',
          hint: 'Pour quel temps : chaud, froid, ou les deux (mixte).',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final warmth in Warmth.values)
              ChoiceChip(
                label: Text(warmth.label),
                selected: data.warmth == warmth,
                // Retaper le choix actuel le désélectionne
                onSelected: (selected) =>
                    onChanged(data.withWarmth(selected ? warmth : null)),
              ),
          ],
        ),
        const _Label('Occasions', hint: 'Plusieurs choix possibles.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final occasion in Occasion.values)
              FilterChip(
                avatar: Icon(occasion.icon, size: 18),
                label: Text(occasion.label),
                selected: data.occasions.contains(occasion),
                onSelected: (_) => onChanged(
                  data.withOccasions(toggled(data.occasions, occasion)),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// Titre de section, avec une aide facultative en dessous
class _Label extends StatelessWidget {
  final String text;
  final String? hint;

  const _Label(this.text, {this.hint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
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

// Puce sélectionnable, avec un appui long optionnel (suppression)
class _ManageableChip extends StatelessWidget {
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback? onLongPress;

  const _ManageableChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: onSelected,
      ),
    );
  }
}

// Boîte de saisie d'un nom. Un StatefulWidget possède et libère son contrôleur
// de texte au bon moment, après l'animation de fermeture.
class _NameDialog extends StatefulWidget {
  final String title;

  const _NameDialog({required this.title});

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(border: OutlineInputBorder()),
        onSubmitted: (value) => Navigator.pop(context, value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}
