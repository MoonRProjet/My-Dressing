import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'clothing_item.dart';
import 'color_detector.dart';

final wardrobeControllerProvider = Provider((ref) => WardrobeController());

class WardrobeController {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // Raccourci vers la collection des vêtements de l'utilisateur connecté
  CollectionReference<Map<String, dynamic>> _wardrobeCollection() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('Utilisateur non connecté');
    return _firestore.collection('users').doc(userId).collection('wardrobe');
  }

  // Sauvegarde l'image dans le dossier de l'application sur le téléphone
  Future<String> _saveImageLocally(File imageFile, String itemId) async {
    final directory = await getApplicationDocumentsDirectory();
    final wardrobeDir = Directory('${directory.path}/wardrobe');

    // Crée le dossier "wardrobe" en local s'il n'existe pas encore
    if (!await wardrobeDir.exists()) {
      await wardrobeDir.create(recursive: true);
    }

    final localPath = '${wardrobeDir.path}/$itemId.jpg';
    final savedImage = await imageFile.copy(localPath);

    return savedImage.path;
  }

  Future<void> addClothingItem({
    required File imageFile,
    required String category,
    required String type,
    DetectedColor? detectedColor,
  }) async {
    // Génération de la référence Firestore pour obtenir un ID unique
    final docRef = _wardrobeCollection().doc();
    final itemId = docRef.id;

    // 1. Copie de la photo dans le stockage du téléphone
    final localImagePath = await _saveImageLocally(imageFile, itemId);

    // 2. Préparation des données
    final newItem = ClothingItem(
      id: itemId,
      imageUrl: localImagePath,
      category: category,
      type: type.trim().isNotEmpty ? type.trim() : null,
      createdAt: DateTime.now(),
      // Seule la couleur exacte est stockée, la famille s'en déduit
      dominantColor: detectedColor?.color.toARGB32(),
    );

    // 3. Envoi des métadonnées vers Firestore
    await docRef.set(newItem.toMap());
  }

  // Modifie la catégorie et le type d'un vêtement existant
  Future<void> updateClothingItem(
    ClothingItem item, {
    required String category,
    required String type,
  }) async {
    await _wardrobeCollection().doc(item.id).update({
      'category': category,
      'type': type.trim().isNotEmpty ? type.trim() : null,
    });
  }

  Future<void> deleteClothingItem(ClothingItem item) async {
    // 1. Supprime le document Firestore
    await _wardrobeCollection().doc(item.id).delete();

    // 2. Supprime la photo locale si elle existe encore
    final file = File(item.imageUrl);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<void> toggleFavorite(ClothingItem item) async {
    await _wardrobeCollection().doc(item.id).update({
      'isFavorite': !item.isFavorite,
    });
  }

  // Relit chaque photo enregistrée et recalcule sa couleur dominante.
  // Renvoie le nombre de vêtements mis à jour.
  Future<int> recalculateColors() async {
    final snapshot = await _wardrobeCollection().get();
    var updated = 0;

    for (final doc in snapshot.docs) {
      final imagePath = doc.data()['imageUrl'] as String?;
      if (imagePath == null) continue;

      final file = File(imagePath);
      if (!await file.exists()) continue; // photo introuvable : on passe

      final detected = await detectDominantColor(file);
      if (detected == null) continue;

      await doc.reference.update({'dominantColor': detected.color.toARGB32()});
      updated++;
    }
    return updated;
  }
}
