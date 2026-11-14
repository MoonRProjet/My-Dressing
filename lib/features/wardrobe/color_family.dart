import 'dart:math' show pow;

import 'package:flutter/material.dart';

// Les familles proposées dans les filtres.
// Chaque valeur porte son libellé et une pastille représentative.
enum ColorFamily {
  black('Noir', Color(0xFF212121)),
  white('Blanc', Color(0xFFFFFFFF)),
  gray('Gris', Color(0xFF9E9E9E)),
  beige('Beige', Color(0xFFD7C4A3)),
  brown('Marron', Color(0xFF795548)),
  red('Rouge', Color(0xFFD32F2F)),
  pink('Rose', Color(0xFFF48FB1)),
  orange('Orange', Color(0xFFF57C00)),
  yellow('Jaune', Color(0xFFFBC02D)),
  green('Vert', Color(0xFF388E3C)),
  teal('Turquoise', Color(0xFF00897B)),
  blue('Bleu', Color(0xFF1976D2)),
  purple('Violet', Color(0xFF7B1FA2));

  final String label;
  final Color swatch;
  const ColorFamily(this.label, this.swatch);

  // Les neutres : les ombres et les reflets en créent sur tous les vêtements
  bool get isNeutral =>
      this == ColorFamily.black ||
      this == ColorFamily.white ||
      this == ColorFamily.gray;

  // Famille d'une couleur quelconque : celle de la nuance la plus proche
  static ColorFamily fromColor(Color color) => ColorShade.nearest(color).family;
}

// Une nuance nommée (couleur de référence) rattachée à une famille.
// Plusieurs nuances partagent une famille : Bleu ciel, Denim, Bleu marine...
// appartiennent toutes à Bleu. Pour corriger une erreur de détection, on
// ajoute ou on ajuste une ligne ici, sans toucher au reste du code.
class ColorShade {
  final String name;
  final Color color;
  final ColorFamily family;

  const ColorShade(this.name, this.color, this.family);

  static const _shades = [
    // Noir
    ColorShade('Noir', Color(0xFF141414), ColorFamily.black),
    ColorShade('Noir délavé', Color(0xFF2A2A2C), ColorFamily.black),
    // Gris
    ColorShade('Anthracite', Color(0xFF3B3E42), ColorFamily.gray),
    ColorShade('Gris foncé', Color(0xFF5A5D61), ColorFamily.gray),
    ColorShade('Gris', Color(0xFF8A8D91), ColorFamily.gray),
    ColorShade('Gris chiné', Color(0xFFA6A8AB), ColorFamily.gray),
    ColorShade('Gris clair', Color(0xFFC9CBCD), ColorFamily.gray),
    ColorShade('Gris perle', Color(0xFFE0E1E3), ColorFamily.gray),
    // Blanc
    ColorShade('Blanc', Color(0xFFF7F7F7), ColorFamily.white),
    ColorShade('Blanc cassé', Color(0xFFF1ECE1), ColorFamily.white),
    ColorShade('Crème', Color(0xFFEFE6D2), ColorFamily.white),
    ColorShade('Ivoire', Color(0xFFF5F0DC), ColorFamily.white),
    // Beige
    ColorShade('Écru', Color(0xFFE4D8BE), ColorFamily.beige),
    ColorShade('Beige clair', Color(0xFFE6D9BF), ColorFamily.beige),
    ColorShade('Beige', Color(0xFFD8C4A0), ColorFamily.beige),
    ColorShade('Sable', Color(0xFFD2B48C), ColorFamily.beige),
    ColorShade('Camel', Color(0xFFB98B5E), ColorFamily.beige),
    ColorShade('Taupe', Color(0xFF8B7D73), ColorFamily.beige),
    // Marron
    ColorShade('Marron clair', Color(0xFFA67B5B), ColorFamily.brown),
    ColorShade('Cognac', Color(0xFF9A5B2E), ColorFamily.brown),
    ColorShade('Rouille', Color(0xFFA0522D), ColorFamily.brown),
    ColorShade('Châtaigne', Color(0xFF7B4B3A), ColorFamily.brown),
    ColorShade('Marron', Color(0xFF6B4A2F), ColorFamily.brown),
    ColorShade('Café', Color(0xFF4B3621), ColorFamily.brown),
    ColorShade('Chocolat', Color(0xFF3A2418), ColorFamily.brown),
    // Rouge
    ColorShade('Rouge vif', Color(0xFFE53935), ColorFamily.red),
    ColorShade('Rouge', Color(0xFFC62828), ColorFamily.red),
    ColorShade('Rouge foncé', Color(0xFFA31F1F), ColorFamily.red),
    ColorShade('Brique', Color(0xFFA8432F), ColorFamily.red),
    ColorShade('Cerise', Color(0xFFC2185B), ColorFamily.red),
    ColorShade('Grenat', Color(0xFF7B1E2E), ColorFamily.red),
    ColorShade('Bordeaux', Color(0xFF5E1A2B), ColorFamily.red),
    // Rose
    ColorShade('Rose pâle', Color(0xFFF6CBD6), ColorFamily.pink),
    ColorShade('Rose poudré', Color(0xFFE8B4BC), ColorFamily.pink),
    ColorShade('Rose', Color(0xFFF08CA8), ColorFamily.pink),
    ColorShade('Rose vif', Color(0xFFFF5C9D), ColorFamily.pink),
    ColorShade('Fuchsia', Color(0xFFD81B7A), ColorFamily.pink),
    ColorShade('Framboise', Color(0xFFB3195A), ColorFamily.pink),
    ColorShade('Vieux rose', Color(0xFFC48793), ColorFamily.pink),
    // Orange
    ColorShade('Pêche', Color(0xFFF8C7A0), ColorFamily.orange),
    ColorShade('Abricot', Color(0xFFFBB36A), ColorFamily.orange),
    ColorShade('Saumon', Color(0xFFF4A18E), ColorFamily.orange),
    ColorShade('Corail', Color(0xFFFF7F6B), ColorFamily.orange),
    ColorShade('Orange', Color(0xFFF57C00), ColorFamily.orange),
    ColorShade('Terracotta', Color(0xFFC0603A), ColorFamily.orange),
    // Jaune
    ColorShade('Jaune pâle', Color(0xFFF5E6A3), ColorFamily.yellow),
    ColorShade('Citron', Color(0xFFF4E04D), ColorFamily.yellow),
    ColorShade('Jaune', Color(0xFFF9C80E), ColorFamily.yellow),
    ColorShade('Doré', Color(0xFFD4AF37), ColorFamily.yellow),
    ColorShade('Moutarde', Color(0xFFC79A1E), ColorFamily.yellow),
    ColorShade('Ocre', Color(0xFFB8860B), ColorFamily.yellow),
    // Vert
    ColorShade('Menthe', Color(0xFFA9DCC0), ColorFamily.green),
    ColorShade('Sauge', Color(0xFF9CAF88), ColorFamily.green),
    ColorShade('Vert clair', Color(0xFF9CCB6B), ColorFamily.green),
    ColorShade('Vert pomme', Color(0xFF6FBF3A), ColorFamily.green),
    ColorShade('Vert', Color(0xFF3A9A4A), ColorFamily.green),
    ColorShade('Émeraude', Color(0xFF0F8F5A), ColorFamily.green),
    ColorShade('Olive', Color(0xFF7B7A2E), ColorFamily.green),
    ColorShade('Kaki', Color(0xFF6D6B3B), ColorFamily.green),
    ColorShade('Vert armée', Color(0xFF4B5320), ColorFamily.green),
    ColorShade('Vert foncé', Color(0xFF1F5130), ColorFamily.green),
    ColorShade('Vert bouteille', Color(0xFF143D2B), ColorFamily.green),
    // Turquoise
    ColorShade('Aqua', Color(0xFF7FD6D0), ColorFamily.teal),
    ColorShade('Turquoise', Color(0xFF169C8F), ColorFamily.teal),
    ColorShade('Bleu canard', Color(0xFF0F6E78), ColorFamily.teal),
    ColorShade('Pétrole', Color(0xFF1F4E5F), ColorFamily.teal),
    // Bleu
    ColorShade('Bleu glacier', Color(0xFFD6E6F2), ColorFamily.blue),
    ColorShade('Bleu bébé', Color(0xFFCFE3F5), ColorFamily.blue),
    ColorShade('Bleu ciel', Color(0xFF9CC8EE), ColorFamily.blue),
    ColorShade('Bleu clair', Color(0xFF6FA8E0), ColorFamily.blue),
    ColorShade('Bleu', Color(0xFF2A6FC9), ColorFamily.blue),
    ColorShade('Bleu roi', Color(0xFF1F4FB5), ColorFamily.blue),
    ColorShade('Cobalt', Color(0xFF0047AB), ColorFamily.blue),
    ColorShade('Denim clair', Color(0xFF8DA2BA), ColorFamily.blue),
    ColorShade('Denim', Color(0xFF56789E), ColorFamily.blue),
    ColorShade('Denim moyen', Color(0xFF4E637C), ColorFamily.blue),
    ColorShade('Denim foncé', Color(0xFF3A4B61), ColorFamily.blue),
    ColorShade('Bleu marine', Color(0xFF1B2A4A), ColorFamily.blue),
    ColorShade('Bleu nuit', Color(0xFF0F1626), ColorFamily.blue),
    // Violet
    ColorShade('Parme', Color(0xFFD9C8EC), ColorFamily.purple),
    ColorShade('Lilas', Color(0xFFC8A2D6), ColorFamily.purple),
    ColorShade('Lavande', Color(0xFFB7A4DC), ColorFamily.purple),
    ColorShade('Mauve', Color(0xFFA67DBF), ColorFamily.purple),
    ColorShade('Violet', Color(0xFF7A3FA0), ColorFamily.purple),
    ColorShade('Indigo', Color(0xFF3F3A8C), ColorFamily.purple),
    ColorShade('Prune', Color(0xFF5B2A5E), ColorFamily.purple),
    ColorShade('Aubergine', Color(0xFF3F1D3A), ColorFamily.purple),
  ];

  // Les nuances converties en Lab une seule fois, pas à chaque comparaison
  static final _labs = [for (final shade in _shades) _toLab(shade.color)];

  // Nuance la plus proche d'une couleur mesurée
  static ColorShade nearest(Color color) {
    final lab = _toLab(color);
    var bestIndex = 0;
    var bestDistance = double.infinity;

    for (var i = 0; i < _shades.length; i++) {
      final ref = _labs[i];
      final dL = lab[0] - ref[0];
      final dA = lab[1] - ref[1];
      final dB = lab[2] - ref[2];
      // Le poids 3 sur a/b rend la teinte plus décisive que la luminosité :
      // un marine très sombre reste du bleu, il ne devient pas du noir
      final distance = dL * dL + 3 * (dA * dA + dB * dB);
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = i;
      }
    }
    return _shades[bestIndex];
  }

  // Conversion sRGB -> Lab. Lab mesure les écarts de couleur comme l'œil :
  // deux couleurs proches en Lab se ressemblent vraiment.
  static List<double> _toLab(Color color) {
    final v = color.toARGB32();

    double linear(int channel) {
      final c = channel / 255;
      return c <= 0.04045
          ? c / 12.92
          : pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = linear((v >> 16) & 0xFF);
    final g = linear((v >> 8) & 0xFF);
    final b = linear(v & 0xFF);

    final x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047;
    final y = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    final z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883;

    double f(double t) =>
        t > 0.008856 ? pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;

    final fx = f(x);
    final fy = f(y);
    final fz = f(z);
    return [116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)];
  }
}
