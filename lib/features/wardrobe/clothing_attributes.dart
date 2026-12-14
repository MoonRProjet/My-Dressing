import 'package:flutter/material.dart';

// Conditions météo auxquelles un vêtement convient
enum WeatherType {
  sunny('Soleil', Icons.wb_sunny_outlined),
  cloudy('Nuageux', Icons.cloud_outlined),
  rain('Pluie', Icons.umbrella_outlined),
  snow('Neige', Icons.ac_unit),
  wind('Vent', Icons.air);

  final String label;
  final IconData icon;
  const WeatherType(this.label, this.icon);
}

// Pour quel temps on porte le vêtement. "Mixte" = les deux.
enum Warmth {
  hot('Temps chaud'),
  cold('Temps froid'),
  mixed('Mixte');

  final String label;
  const Warmth(this.label);
}

// Lit la température stockée dans Firestore. Les anciennes valeurs
// (5 niveaux) sont converties vers les 3 actuelles : rien n'est perdu.
Warmth? parseWarmth(String? name) {
  switch (name) {
    case 'veryLight':
    case 'light':
      return Warmth.hot;
    case 'medium':
      return Warmth.mixed;
    case 'warm':
    case 'veryWarm':
      return Warmth.cold;
  }
  return enumFromName(name, Warmth.values);
}

// Occasions pour lesquelles on porte un vêtement
enum Occasion {
  casual('Décontracté', Icons.weekend_outlined),
  work('Travail', Icons.work_outline),
  evening('Soirée', Icons.nightlife_outlined),
  sport('Sport', Icons.fitness_center),
  ceremony('Cérémonie', Icons.celebration_outlined);

  final String label;
  final IconData icon;
  const Occasion(this.label, this.icon);
}

// Retrouve une valeur d'enum à partir de son nom stocké dans Firestore
T? enumFromName<T extends Enum>(String? name, List<T> values) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return null;
}

// Lit une liste de noms stockée dans Firestore et la convertit en ensemble d'enums
Set<T> parseEnumSet<T extends Enum>(dynamic raw, List<T> values) {
  if (raw is! List) return {};
  final names = raw.whereType<String>().toSet();
  return {
    for (final value in values)
      if (names.contains(value.name)) value,
  };
}

// Convertit des enums en liste de noms, pour Firestore
List<String> enumNames(Iterable<Enum> values) => [
  for (final value in values) value.name,
];

// Ajoute la valeur à l'ensemble si absente, la retire sinon (copie, jamais en place)
Set<T> toggled<T>(Set<T> set, T value) {
  final next = {...set};
  if (!next.add(value)) next.remove(value);
  return next;
}