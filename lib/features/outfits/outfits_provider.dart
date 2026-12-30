import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'outfit.dart';

// Flux temps réel des tenues de l'utilisateur connecté (plus récentes d'abord)
final outfitsStreamProvider = StreamProvider<List<Outfit>>((ref) {
  final userId = ref.watch(authStateProvider).value?.uid;
  if (userId == null) return Stream.value(const []);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('outfits')
      .snapshots()
      .map((snapshot) {
        final list = snapshot.docs
            .map((doc) => Outfit.fromMap(doc.data(), doc.id))
            .toList();
        final epoch = DateTime.fromMillisecondsSinceEpoch(0);
        list.sort(
          (a, b) => (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch),
        );
        return list;
      });
});
