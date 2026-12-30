import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_dressing/features/outfits/outfit.dart';
import 'package:my_dressing/features/outfits/outfit_editor_provider.dart';
import 'package:my_dressing/features/wardrobe/clothing_attributes.dart';
import 'package:my_dressing/features/wardrobe/clothing_item.dart';

void main() {
  group('Outfit & OutfitPiece sérialisation', () {
    test('toMap puis fromMap conserve toutes les propriétés', () {
      final original = Outfit(
        id: 'o1',
        name: 'Bureau',
        previewPath: '/tmp/o1.png',
        pieces: const [
          OutfitPiece(
            id: 'p1',
            itemId: 'item1',
            x: 0.4,
            y: 0.3,
            scale: 1.2,
            rotation: 0.5,
            zIndex: 0,
          ),
          OutfitPiece(id: 'p2', itemId: 'item2', x: 0.6, y: 0.7, zIndex: 1),
        ],
        weathers: const {WeatherType.sunny, WeatherType.cloudy},
        warmth: Warmth.mixed,
        occasions: const {Occasion.work},
      );

      final restored = Outfit.fromMap(original.toMap(), 'o1');
      expect(restored.id, 'o1');
      expect(restored.name, 'Bureau');
      expect(restored.previewPath, '/tmp/o1.png');
      expect(restored.pieces.length, 2);
      expect(restored.pieces.first.x, 0.4);
      expect(restored.pieces.first.scale, 1.2);
      expect(restored.pieces.first.rotation, 0.5);
      expect(restored.weathers, {WeatherType.sunny, WeatherType.cloudy});
      expect(restored.warmth, Warmth.mixed);
      expect(restored.occasions, {Occasion.work});
    });
  });

  group('suggestOutfitAttributes', () {
    test('calcule l’intersection des météos/occasions et la température commune', () {
      final items = [
        ClothingItem(
          id: '1',
          imageUrl: '',
          category: 'Hauts',
          weathers: const {WeatherType.sunny, WeatherType.cloudy},
          warmth: Warmth.hot,
          occasions: const {Occasion.casual, Occasion.work},
        ),
        ClothingItem(
          id: '2',
          imageUrl: '',
          category: 'Bas',
          weathers: const {WeatherType.sunny},
          warmth: Warmth.hot,
          occasions: const {Occasion.casual},
        ),
      ];

      final suggested = suggestOutfitAttributes(items);
      expect(suggested.weathers, {WeatherType.sunny});
      expect(suggested.warmth, Warmth.hot);
      expect(suggested.occasions, {Occasion.casual});
    });

    test('bascule sur union si intersection vide et Mixte si températures différentes', () {
      final items = [
        ClothingItem(
          id: '1',
          imageUrl: '',
          category: 'Hauts',
          weathers: const {WeatherType.sunny},
          warmth: Warmth.hot,
        ),
        ClothingItem(
          id: '2',
          imageUrl: '',
          category: 'Vestes',
          weathers: const {WeatherType.rain},
          warmth: Warmth.cold,
        ),
      ];

      final suggested = suggestOutfitAttributes(items);
      expect(suggested.weathers, {WeatherType.sunny, WeatherType.rain});
      expect(suggested.warmth, Warmth.mixed);
      expect(suggested.occasions, isEmpty);
    });
  });

  group('OutfitEditorNotifier', () {
    test('gère ajout, calques, duplication, suppression et undo/redo', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(outfitEditorProvider.notifier);

      notifier.addItem('itemA');
      notifier.addItem('itemB');
      var state = container.read(outfitEditorProvider);
      expect(state.pieces.length, 2);
      final idA = state.pieces[0].id;
      final idB = state.pieces[1].id;
      expect(state.selectedPieceId, idB);

      // Envoie B à l'arrière-plan
      notifier.sendSelectedToBack();
      state = container.read(outfitEditorProvider);
      expect(state.sortedPieces.first.id, idB);
      expect(state.sortedPieces.last.id, idA);

      // Ramène B au premier plan
      notifier.bringSelectedToFront();
      state = container.read(outfitEditorProvider);
      expect(state.sortedPieces.last.id, idB);

      // Duplique B
      notifier.duplicateSelected();
      state = container.read(outfitEditorProvider);
      expect(state.pieces.length, 3);

      // Annule la duplication
      notifier.undo();
      state = container.read(outfitEditorProvider);
      expect(state.pieces.length, 2);
      expect(state.canRedo, isTrue);

      // Rétablit la duplication puis sélectionne et supprime la pièce
      notifier.redo();
      state = container.read(outfitEditorProvider);
      expect(state.pieces.length, 3);

      notifier.select(state.pieces.last.id);
      notifier.removeSelected();
      state = container.read(outfitEditorProvider);
      expect(state.pieces.length, 2);
      expect(state.selectedPieceId, isNull);
    });

    test('borne la position et le zoom dans les limites du canvas', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(outfitEditorProvider.notifier);
      notifier.addItem('itemA');
      final id = container.read(outfitEditorProvider).pieces.first.id;

      notifier.updatePieceTransform(
        id,
        x: 2.5,
        y: -1.0,
        scale: 10.0,
        rotation: 1.5,
      );

      final piece = container.read(outfitEditorProvider).pieces.first;
      expect(piece.x, 0.95);
      expect(piece.y, 0.05);
      expect(piece.scale, 2.5);
      expect(piece.rotation, 1.5);
    });
  });
}
