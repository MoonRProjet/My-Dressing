import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';

// Catégories fournies par défaut : catégorie mère -> sous-catégories.
// L'ordre d'insertion est conservé : c'est l'ordre d'affichage.
const defaultCategoryTree = <String, List<String>>{
  'Hauts': [
    'T-shirt',
    'Chemise',
    'Polo',
    'Débardeur',
    'Pull',
    'Sweat',
    'Gilet',
  ],
  'Bas': ['Jean', 'Pantalon', 'Short', 'Jupe', 'Jogging', 'Legging'],
  'Robes': ['Robe', 'Combinaison'],
  'Vestes': [
    'Veste',
    'Blouson',
    'Manteau',
    'Doudoune',
    'Imperméable',
    'Trench',
  ],
  'Chaussures': [
    'Baskets',
    'Bottines',
    'Bottes',
    'Sandales',
    'Chaussures de ville',
  ],
  'Accessoires': [
    'Casquette',
    'Bonnet',
    'Écharpe',
    'Gants',
    'Ceinture',
    'Sac',
    'Lunettes',
  ],
  'Autre': [],
};

// Catégories par défaut + celles que l'utilisateur a ajoutées
class CategoriesConfig {
  final List<String> customCategories;
  final Map<String, List<String>> customSubcategories;

  const CategoriesConfig({
    this.customCategories = const [],
    this.customSubcategories = const {},
  });

  List<String> get categories => [
    ...defaultCategoryTree.keys,
    ...customCategories.where((c) => !defaultCategoryTree.containsKey(c)),
  ];

  List<String> subcategoriesOf(String category) {
    final defaults = defaultCategoryTree[category] ?? const <String>[];
    final custom = customSubcategories[category] ?? const <String>[];
    return [...defaults, ...custom.where((s) => !defaults.contains(s))];
  }

  bool isCustomCategory(String category) =>
      customCategories.contains(category) &&
      !defaultCategoryTree.containsKey(category);

  bool isCustomSubcategory(String category, String sub) =>
      (customSubcategories[category] ?? const <String>[]).contains(sub) &&
      !(defaultCategoryTree[category] ?? const <String>[]).contains(sub);

  bool get hasCustom =>
      customCategories.isNotEmpty ||
      customSubcategories.values.any((list) => list.isNotEmpty);

  factory CategoriesConfig.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const CategoriesConfig();
    final rawSubs = map['customSubcategories'];
    return CategoriesConfig(
      customCategories: List<String>.from(map['customCategories'] ?? const []),
      customSubcategories: rawSubs is Map
          ? {
              for (final entry in rawSubs.entries)
                entry.key as String: List<String>.from(entry.value as List),
            }
          : const {},
    );
  }
}

// Écoute le document des catégories personnalisées de l'utilisateur
final categoriesConfigProvider = StreamProvider<CategoriesConfig>((ref) {
  final userId = ref.watch(authStateProvider).value?.uid;
  if (userId == null) return Stream.value(const CategoriesConfig());

  return FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('settings')
      .doc('categories')
      .snapshots()
      .map((doc) => CategoriesConfig.fromMap(doc.data()));
});

// Version synchrone : les valeurs par défaut tant que Firestore n'a pas répondu
final categoriesProvider = Provider<CategoriesConfig>((ref) {
  return ref.watch(categoriesConfigProvider).value ?? const CategoriesConfig();
});

final categoriesControllerProvider = Provider((ref) => CategoriesController());

class CategoriesController {
  DocumentReference<Map<String, dynamic>> _doc() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) throw Exception('Utilisateur non connecté');
    return FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('settings')
        .doc('categories');
  }

  // set avec merge : crée le document s'il n'existe pas, sans écraser le reste.
  // arrayUnion / arrayRemove modifient la liste sans la relire.
  Future<void> addCategory(String name) => _doc().set({
    'customCategories': FieldValue.arrayUnion([name.trim()]),
  }, SetOptions(merge: true));

  Future<void> removeCategory(String name) => _doc().set({
    'customCategories': FieldValue.arrayRemove([name]),
    'customSubcategories': {name: FieldValue.delete()},
  }, SetOptions(merge: true));

  Future<void> addSubcategory(String category, String name) => _doc().set({
    'customSubcategories': {
      category: FieldValue.arrayUnion([name.trim()]),
    },
  }, SetOptions(merge: true));

  Future<void> removeSubcategory(String category, String name) => _doc().set({
    'customSubcategories': {
      category: FieldValue.arrayRemove([name]),
    },
  }, SetOptions(merge: true));
}
