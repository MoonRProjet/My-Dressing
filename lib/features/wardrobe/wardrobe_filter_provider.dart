import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'categories_provider.dart';
import 'clothing_attributes.dart';
import 'clothing_item.dart';
import 'color_family.dart';
import 'wardrobe_provider.dart';

// L'ensemble des filtres, dans un objet immuable.
// Dans une section : "ou" (Hauts ou Bas). Entre sections : "et".
class WardrobeFilters {
  final Set<String> categories;
  final Set<String> types; // sous-catégories
  final Set<ColorFamily> colorFamilies;
  final Set<WeatherType> weathers;
  final Set<Warmth> warmths;
  final Set<Occasion> occasions;
  final bool onlyFavorites;
  final bool onlyIncomplete;

  const WardrobeFilters({
    this.categories = const {},
    this.types = const {},
    this.colorFamilies = const {},
    this.weathers = const {},
    this.warmths = const {},
    this.occasions = const {},
    this.onlyFavorites = false,
    this.onlyIncomplete = false,
  });

  int get activeCount =>
      categories.length +
      types.length +
      colorFamilies.length +
      weathers.length +
      warmths.length +
      occasions.length +
      (onlyFavorites ? 1 : 0) +
      (onlyIncomplete ? 1 : 0);

  bool get isActive => activeCount > 0;

  // Un vêtement passe si chaque section active l'accepte.
  // Filtres stricts : un vêtement dont l'information n'est pas renseignée
  // ne passe pas dès que le filtre correspondant est actif.
  bool matches(ClothingItem item) {
    final family = item.colorFamily;

    final matchesCategory =
        categories.isEmpty || categories.contains(item.category);
    final matchesType =
        types.isEmpty || (item.type != null && types.contains(item.type));
    final matchesColor =
        colorFamilies.isEmpty ||
        (family != null && colorFamilies.contains(family));
    final matchesWeather =
        weathers.isEmpty || item.weathers.any(weathers.contains);
    final matchesWarmth =
        warmths.isEmpty ||
        (item.warmth != null && warmths.contains(item.warmth));
    final matchesOccasion =
        occasions.isEmpty || item.occasions.any(occasions.contains);
    final matchesFavorite = !onlyFavorites || item.isFavorite;
    final matchesIncomplete = !onlyIncomplete || item.isIncomplete;

    return matchesCategory &&
        matchesType &&
        matchesColor &&
        matchesWeather &&
        matchesWarmth &&
        matchesOccasion &&
        matchesFavorite &&
        matchesIncomplete;
  }

  // Copie avec quelques champs modifiés (l'objet lui-même ne change jamais)
  WardrobeFilters copyWith({
    Set<String>? categories,
    Set<String>? types,
    Set<ColorFamily>? colorFamilies,
    Set<WeatherType>? weathers,
    Set<Warmth>? warmths,
    Set<Occasion>? occasions,
    bool? onlyFavorites,
    bool? onlyIncomplete,
  }) {
    return WardrobeFilters(
      categories: categories ?? this.categories,
      types: types ?? this.types,
      colorFamilies: colorFamilies ?? this.colorFamilies,
      weathers: weathers ?? this.weathers,
      warmths: warmths ?? this.warmths,
      occasions: occasions ?? this.occasions,
      onlyFavorites: onlyFavorites ?? this.onlyFavorites,
      onlyIncomplete: onlyIncomplete ?? this.onlyIncomplete,
    );
  }
}

class FiltersNotifier extends Notifier<WardrobeFilters> {
  @override
  WardrobeFilters build() {
    // Réinitialise les filtres automatiquement au changement de compte
    ref.watch(authStateProvider.select((s) => s.value?.uid));
    return const WardrobeFilters();
  }

  void apply(WardrobeFilters filters) => state = filters;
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
  WardrobeSort build() {
    ref.watch(authStateProvider.select((s) => s.value?.uid));
    return WardrobeSort.newest;
  }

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

int _categoryIndex(String category, List<String> categoryOrder) {
  final index = categoryOrder.indexOf(category);
  // Une catégorie absente de la liste connue est placée en fin de tri
  return index == -1 ? categoryOrder.length : index;
}

int _compareItems(
  WardrobeSort sort,
  ClothingItem a,
  ClothingItem b,
  List<String> categoryOrder,
) {
  final result = switch (sort) {
    WardrobeSort.newest => _compareDates(b, a),
    WardrobeSort.oldest => _compareDates(a, b),
    // Ordre d'affichage des catégories (Hauts, Bas, ...)
    WardrobeSort.category => _categoryIndex(
      a.category,
      categoryOrder,
    ).compareTo(_categoryIndex(b.category, categoryOrder)),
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
  final categoryOrder = ref.watch(categoriesProvider).categories;
  final wardrobe = ref.watch(wardrobeStreamProvider);

  return wardrobe.whenData((items) {
    final filtered = items.where(filters.matches).toList();
    filtered.sort((a, b) => _compareItems(sort, a, b, categoryOrder));
    return filtered;
  });
});
