import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'clothing_item.dart';
import 'color_family.dart';
import 'wardrobe_provider.dart';

// L'ensemble des filtres, dans un objet immuable.
// Dans une section : "ou" (Hauts ou Bas). Entre sections : "et".
class WardrobeFilters {
  final Set<String> categories;
  final Set<ColorFamily> colorFamilies;
  final bool onlyFavorites;

  const WardrobeFilters({
    this.categories = const {},
    this.colorFamilies = const {},
    this.onlyFavorites = false,
  });

  int get activeCount =>
      categories.length + colorFamilies.length + (onlyFavorites ? 1 : 0);

  bool get isActive => activeCount > 0;

  // Un vêtement passe si chaque section active l'accepte
  bool matches(ClothingItem item) {
    final matchesCategory =
        categories.isEmpty || categories.contains(item.category);
    final family = item.colorFamily;
    final matchesColor =
        colorFamilies.isEmpty ||
        (family != null && colorFamilies.contains(family));
    final matchesFavorite = !onlyFavorites || item.isFavorite;
    return matchesCategory && matchesColor && matchesFavorite;
  }

  // Copie avec quelques champs modifiés (l'objet lui-même ne change jamais)
  WardrobeFilters copyWith({
    Set<String>? categories,
    Set<ColorFamily>? colorFamilies,
    bool? onlyFavorites,
  }) {
    return WardrobeFilters(
      categories: categories ?? this.categories,
      colorFamilies: colorFamilies ?? this.colorFamilies,
      onlyFavorites: onlyFavorites ?? this.onlyFavorites,
    );
  }
}

class FiltersNotifier extends Notifier<WardrobeFilters> {
  @override
  WardrobeFilters build() => const WardrobeFilters();

  void apply(WardrobeFilters filters) => state = filters;

  void removeCategory(String category) {
    state = state.copyWith(categories: {...state.categories}..remove(category));
  }

  void removeColorFamily(ColorFamily family) {
    state = state.copyWith(
      colorFamilies: {...state.colorFamilies}..remove(family),
    );
  }

  void clearFavorites() => state = state.copyWith(onlyFavorites: false);
}

final filtersProvider = NotifierProvider<FiltersNotifier, WardrobeFilters>(
  FiltersNotifier.new,
);

// Les tris possibles. Chaque valeur porte son libellé pour le menu.
enum WardrobeSort {
  newest('Plus récents'),
  oldest('Plus anciens'),
  category('Catégorie'),
  color('Couleur');

  final String label;
  const WardrobeSort(this.label);
}

// Garde le tri choisi. Par défaut : les plus récents d'abord.
class SortNotifier extends Notifier<WardrobeSort> {
  @override
  WardrobeSort build() => WardrobeSort.newest;

  void select(WardrobeSort sort) => state = sort;
}

final sortProvider = NotifierProvider<SortNotifier, WardrobeSort>(
  SortNotifier.new,
);

// Compare deux dates. Un vêtement sans createdAt compte comme le plus ancien.
int _compareDates(ClothingItem a, ClothingItem b) {
  final epoch = DateTime.fromMillisecondsSinceEpoch(0);
  return (a.createdAt ?? epoch).compareTo(b.createdAt ?? epoch);
}

// Tri par couleur : d'abord par famille, puis par nuance.
// Les vêtements sans couleur passent en dernier.
int _compareColors(ClothingItem a, ClothingItem b) {
  final shadeA = a.colorShade;
  final shadeB = b.colorShade;
  if (shadeA == null && shadeB == null) return 0;
  if (shadeA == null) return 1;
  if (shadeB == null) return -1;
  final byFamily = shadeA.family.index.compareTo(shadeB.family.index);
  if (byFamily != 0) return byFamily;
  return shadeA.name.compareTo(shadeB.name);
}

int _compareItems(WardrobeSort sort, ClothingItem a, ClothingItem b) {
  final result = switch (sort) {
    WardrobeSort.newest => _compareDates(b, a),
    WardrobeSort.oldest => _compareDates(a, b),
    // Ordre de la liste wardrobeCategories (Hauts, Bas, ...)
    WardrobeSort.category =>
      wardrobeCategories
          .indexOf(a.category)
          .compareTo(wardrobeCategories.indexOf(b.category)),
    WardrobeSort.color => _compareColors(a, b),
  };
  if (result != 0) return result;
  // Égalité : le plus récent d'abord, pour un ordre stable
  return _compareDates(b, a);
}

// Combine le flux Firestore, les filtres actifs et le tri choisi.
// whenData garde les états chargement/erreur et ne transforme que les données.
final filteredWardrobeProvider = Provider<AsyncValue<List<ClothingItem>>>((
  ref,
) {
  final filters = ref.watch(filtersProvider);
  final sort = ref.watch(sortProvider);
  final wardrobe = ref.watch(wardrobeStreamProvider);

  return wardrobe.whenData((items) {
    final filtered = items.where(filters.matches).toList();
    filtered.sort((a, b) => _compareItems(sort, a, b));
    return filtered;
  });
});
