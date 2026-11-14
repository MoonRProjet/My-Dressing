import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'clothing_item.dart';

// Fournit un flux de données (Stream) qui écoute la base de données en direct
final wardrobeStreamProvider = StreamProvider<List<ClothingItem>>((ref) {
  // watch : le flux repart avec le bon utilisateur à chaque (dé)connexion
  final userId = ref.watch(authStateProvider).value?.uid;
  if (userId == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('wardrobe')
      .snapshots()
      .map((snapshot) {
        // Transforme chaque document brut de la base de données en objet ClothingItem
        return snapshot.docs
            .map((doc) => ClothingItem.fromMap(doc.data(), doc.id))
            .toList();
      });
});
