import 'package:cloud_firestore/cloud_firestore.dart';

import '../wardrobe/clothing_attributes.dart';
import '../wardrobe/clothing_item.dart';

// Un vêtement placé sur le canvas d'une tenue.
// Les positions x et y sont normalisées (0.0 à 1.0) pour s'adapter à tous les écrans.
class OutfitPiece {
  final String id; // Identifiant unique sur le canvas (autorise les doublons)
  final String itemId; // Référence au document ClothingItem
  final double x;
  final double y;
  final double scale;
  final double rotation; // En radians
  final int zIndex;

  const OutfitPiece({
    required this.id,
    required this.itemId,
    this.x = 0.5,
    this.y = 0.5,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 0,
  });

  OutfitPiece copyWith({
    String? id,
    String? itemId,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    int? zIndex,
  }) {
    return OutfitPiece(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'itemId': itemId,
    'x': x,
    'y': y,
    'scale': scale,
    'rotation': rotation,
    'zIndex': zIndex,
  };

  factory OutfitPiece.fromMap(Map<String, dynamic> map) {
    return OutfitPiece(
      id: (map['id'] as String?) ?? (map['itemId'] as String? ?? ''),
      itemId: (map['itemId'] as String?) ?? '',
      x: (map['x'] as num?)?.toDouble() ?? 0.5,
      y: (map['y'] as num?)?.toDouble() ?? 0.5,
      scale: (map['scale'] as num?)?.toDouble() ?? 1.0,
      rotation: (map['rotation'] as num?)?.toDouble() ?? 0.0,
      zIndex: (map['zIndex'] as num?)?.toInt() ?? 0,
    );
  }
}

// Une tenue composée de références de vêtements + un aperçu PNG enregistré en local.
class Outfit {
  final String id;
  final String name;
  final String? previewPath; // Chemin local : <documents>/outfits/<id>.png
  final DateTime? createdAt;
  final List<OutfitPiece> pieces;
  final Set<WeatherType> weathers;
  final Warmth? warmth;
  final Set<Occasion> occasions;

  const Outfit({
    required this.id,
    required this.name,
    this.previewPath,
    this.createdAt,
    this.pieces = const [],
    this.weathers = const {},
    this.warmth,
    this.occasions = const {},
  });

  Map<String, dynamic> toMap() {
    final created = createdAt;
    return {
      'id': id,
      'name': name,
      'previewPath': previewPath,
      'createdAt': created != null ? Timestamp.fromDate(created) : null,
      'pieces': [for (final p in pieces) p.toMap()],
      'weathers': enumNames(weathers),
      'warmth': warmth?.name,
      'occasions': enumNames(occasions),
    };
  }

  factory Outfit.fromMap(Map<String, dynamic> map, String documentId) {
    final rawPieces = map['pieces'];
    return Outfit(
      id: documentId,
      name: (map['name'] as String?) ?? 'Tenue',
      previewPath: map['previewPath'] as String?,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      pieces: rawPieces is List
          ? [
              for (final raw in rawPieces)
                if (raw is Map<String, dynamic>) OutfitPiece.fromMap(raw),
            ]
          : const [],
      weathers: parseEnumSet(map['weathers'], WeatherType.values),
      warmth: parseWarmth(map['warmth']),
      occasions: parseEnumSet(map['occasions'], Occasion.values),
    );
  }
}

// Calcule des attributs par défaut pour une tenue à partir de ses vêtements.
// Pour météo et occasions : intersection des pièces renseignées, sinon union.
// Pour température : valeur commune si homogène, sinon Mixte.
({Set<WeatherType> weathers, Warmth? warmth, Set<Occasion> occasions})
suggestOutfitAttributes(List<ClothingItem> items) {
  Set<T> combineSets<T>(Iterable<Set<T>> sets) {
    final nonEmpty = sets.where((s) => s.isNotEmpty).toList();
    if (nonEmpty.isEmpty) return {};
    final intersection = nonEmpty.reduce((a, b) => a.intersection(b));
    if (intersection.isNotEmpty) return intersection;
    return nonEmpty.reduce((a, b) => a.union(b));
  }

  final weathers = combineSets(items.map((i) => i.weathers));
  final occasions = combineSets(items.map((i) => i.occasions));

  final warmths = items.map((i) => i.warmth).whereType<Warmth>().toSet();
  final Warmth? warmth;
  if (warmths.isEmpty) {
    warmth = null;
  } else if (warmths.length == 1) {
    warmth = warmths.first;
  } else {
    warmth = Warmth.mixed;
  }

  return (weathers: weathers, warmth: warmth, occasions: occasions);
}
