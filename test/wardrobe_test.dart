import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_dressing/features/wardrobe/categories_provider.dart';
import 'package:my_dressing/features/wardrobe/clothing_attributes.dart';
import 'package:my_dressing/features/wardrobe/clothing_item.dart';
import 'package:my_dressing/features/wardrobe/color_family.dart';
import 'package:my_dressing/features/wardrobe/wardrobe_filter_provider.dart';

void main() {
  group('ColorShade.nearest & ColorFamily.fromColor', () {
    test('identifie correctement les couleurs de base', () {
      expect(ColorFamily.fromColor(const Color(0xFF101010)), ColorFamily.black);
      expect(ColorFamily.fromColor(const Color(0xFFFAFAFA)), ColorFamily.white);
      expect(ColorFamily.fromColor(const Color(0xFF888888)), ColorFamily.gray);
      expect(ColorFamily.fromColor(const Color(0xFFC62828)), ColorFamily.red);
      expect(ColorFamily.fromColor(const Color(0xFF2E7D32)), ColorFamily.green);
    });

    test('classe un bleu marine très sombre en bleu et non en noir', () {
      const darkNavy = Color(0xFF1B2A4A);
      final shade = ColorShade.nearest(darkNavy);
      expect(shade.name, 'Bleu marine');
      expect(shade.family, ColorFamily.blue);
    });
  });

  group('parseWarmth', () {
    test('convertit les anciennes valeurs à 5 niveaux', () {
      expect(parseWarmth('veryLight'), Warmth.hot);
      expect(parseWarmth('light'), Warmth.hot);
      expect(parseWarmth('medium'), Warmth.mixed);
      expect(parseWarmth('warm'), Warmth.cold);
      expect(parseWarmth('veryWarm'), Warmth.cold);
    });

    test('lit les nouvelles valeurs et gère null / inconnu', () {
      expect(parseWarmth('hot'), Warmth.hot);
      expect(parseWarmth('cold'), Warmth.cold);
      expect(parseWarmth('mixed'), Warmth.mixed);
      expect(parseWarmth(null), isNull);
      expect(parseWarmth('invalide'), isNull);
    });
  });

  group('WardrobeFilters.matches', () {
    final completeRainCoat = ClothingItem(
      id: '1',
      imageUrl: '/tmp/1.jpg',
      category: 'Vestes',
      type: 'Imperméable',
      isFavorite: true,
      dominantColor: const Color(0xFF1B2A4A).toARGB32(),
      weathers: const {WeatherType.rain, WeatherType.wind},
      warmth: Warmth.mixed,
      occasions: const {Occasion.casual, Occasion.work},
    );

    final incompleteShirt = ClothingItem(
      id: '2',
      imageUrl: '/tmp/2.jpg',
      category: 'Hauts',
      type: 'T-shirt',
      dominantColor: const Color(0xFFF7F7F7).toARGB32(),
    );

    test('accepte tout quand aucun filtre n’est actif', () {
      const filters = WardrobeFilters();
      expect(filters.isActive, isFalse);
      expect(filters.matches(completeRainCoat), isTrue);
      expect(filters.matches(incompleteShirt), isTrue);
    });

    test('applique des filtres stricts sur les champs non renseignés', () {
      const rainFilter = WardrobeFilters(weathers: {WeatherType.rain});
      expect(rainFilter.matches(completeRainCoat), isTrue);
      expect(rainFilter.matches(incompleteShirt), isFalse);

      const warmthFilter = WardrobeFilters(warmths: {Warmth.hot});
      expect(warmthFilter.matches(incompleteShirt), isFalse);

      const occasionFilter = WardrobeFilters(occasions: {Occasion.casual});
      expect(occasionFilter.matches(incompleteShirt), isFalse);
    });

    test('Mixte ne ressort pas sous Temps chaud ni Temps froid', () {
      const hotFilter = WardrobeFilters(warmths: {Warmth.hot});
      const coldFilter = WardrobeFilters(warmths: {Warmth.cold});
      const mixedFilter = WardrobeFilters(warmths: {Warmth.mixed});

      expect(hotFilter.matches(completeRainCoat), isFalse);
      expect(coldFilter.matches(completeRainCoat), isFalse);
      expect(mixedFilter.matches(completeRainCoat), isTrue);
    });

    test('combine OU dans une section et ET entre sections', () {
      const filters = WardrobeFilters(
        categories: {'Hauts', 'Vestes'},
        colorFamilies: {ColorFamily.blue},
        onlyFavorites: true,
      );
      expect(filters.activeCount, 4);
      expect(filters.matches(completeRainCoat), isTrue);
      expect(filters.matches(incompleteShirt), isFalse);
    });

    test('filtre À compléter ne garde que les vêtements incomplets', () {
      const incompleteFilter = WardrobeFilters(onlyIncomplete: true);
      expect(completeRainCoat.isIncomplete, isFalse);
      expect(incompleteShirt.isIncomplete, isTrue);
      expect(incompleteFilter.matches(completeRainCoat), isFalse);
      expect(incompleteFilter.matches(incompleteShirt), isTrue);
    });
  });

  group('CategoriesConfig', () {
    test('fusionne les catégories par défaut et personnalisées sans doublon', () {
      final config = CategoriesConfig.fromMap({
        'customCategories': ['Hauts', 'Sport'],
        'customSubcategories': {
          'Hauts': ['T-shirt', 'Body'],
          'Sport': ['Maillot'],
        },
      });

      expect(config.categories.where((c) => c == 'Hauts').length, 1);
      expect(config.categories.last, 'Sport');
      expect(config.isCustomCategory('Hauts'), isFalse);
      expect(config.isCustomCategory('Sport'), isTrue);

      final hautsSubs = config.subcategoriesOf('Hauts');
      expect(hautsSubs.where((s) => s == 'T-shirt').length, 1);
      expect(hautsSubs.last, 'Body');
      expect(config.isCustomSubcategory('Hauts', 'T-shirt'), isFalse);
      expect(config.isCustomSubcategory('Hauts', 'Body'), isTrue);
      expect(config.subcategoriesOf('Sport'), ['Maillot']);
    });
  });
}
