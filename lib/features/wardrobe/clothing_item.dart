import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/painting.dart';

import 'color_family.dart';

// Catégories de vêtements, partagées par l'ajout, la modification et les filtres
const wardrobeCategories = [
  'Hauts',
  'Bas',
  'Chaussures',
  'Accessoires',
  'Autre',
];

class ClothingItem {
  final String id;
  final String imageUrl;
  final String category; // Ex: Haut, Bas, Chaussures
  final String? type; // Ex: T-shirt, Jean
  final bool isFavorite;
  final DateTime? createdAt; // null pour les vêtements ajoutés avant ce champ
  final int?
  dominantColor; // Couleur détectée, au format ARGB. null si inconnue

  ClothingItem({
    required this.id,
    required this.imageUrl,
    required this.category,
    this.type,
    this.isFavorite = false,
    this.createdAt,
    this.dominantColor,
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
    };
  }

  // Reconstruit un objet à partir des données de Firestore
  factory ClothingItem.fromMap(Map<String, dynamic> map, String documentId) {
    return ClothingItem(
      id: documentId,
      imageUrl: map['imageUrl'] ?? '',
      category: map['category'] ?? 'Autre',
      type: map['type'],
      isFavorite: map['isFavorite'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      dominantColor: map['dominantColor'],
    );
  }
}
