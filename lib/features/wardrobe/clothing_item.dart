import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/painting.dart';

import 'clothing_attributes.dart';
import 'color_family.dart';

class ClothingItem {
  final String id;
  final String imageUrl;
  final String category; // Catégorie mère. Ex: Hauts, Bas, Chaussures
  final String? type; // Sous-catégorie. Ex: T-shirt, Jean
  final bool isFavorite;
  final DateTime? createdAt; // null pour les vêtements ajoutés avant ce champ
  final int?
  dominantColor; // Couleur détectée, au format ARGB. null si inconnue
  final Set<WeatherType> weathers; // vide = non renseigné
  final Warmth? warmth; // null = non renseigné
  final Set<Occasion> occasions; // vide = non renseigné

  ClothingItem({
    required this.id,
    required this.imageUrl,
    required this.category,
    this.type,
    this.isFavorite = false,
    this.createdAt,
    this.dominantColor,
    this.weathers = const {},
    this.warmth,
    this.occasions = const {},
  });

  // Couleur principale exacte, pour les pastilles
  Color? get mainColor => dominantColor == null ? null : Color(dominantColor!);

  // Nuance nommée la plus proche (ex: "Bleu marine")
  ColorShade? get colorShade {
    final main = mainColor;
    return main == null ? null : ColorShade.nearest(main);
  }

  // Famille pour les filtres (ex: "Bleu"). Calculée, jamais stockée.
  ColorFamily? get colorFamily => colorShade?.family;

  // Vrai s'il manque au moins un attribut (météo, température ou occasion)
  bool get isIncomplete =>
      weathers.isEmpty || warmth == null || occasions.isEmpty;

  // Convertit l'objet en format compatible avec la base de données Firestore
  Map<String, dynamic> toMap() {
    final created = createdAt;
    return {
      'id': id,
      'imageUrl': imageUrl,
      'category': category,
      'type': type,
      'isFavorite': isFavorite,
      'createdAt': created != null ? Timestamp.fromDate(created) : null,
      'dominantColor': dominantColor,
      'weathers': enumNames(weathers),
      'warmth': warmth?.name,
      'occasions': enumNames(occasions),
    };
  }

  // Reconstruit un objet à partir des données de Firestore.
  // Les anciens documents n'ont pas les nouveaux champs : valeurs neutres.
  factory ClothingItem.fromMap(Map<String, dynamic> map, String documentId) {
    return ClothingItem(
      id: documentId,
      imageUrl: map['imageUrl'] ?? '',
      category: map['category'] ?? 'Autre',
      type: map['type'],
      isFavorite: map['isFavorite'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      dominantColor: map['dominantColor'],
      weathers: parseEnumSet(map['weathers'], WeatherType.values),
      warmth: parseWarmth(map['warmth']),
      occasions: parseEnumSet(map['occasions'], Occasion.values),
    );
  }
}
