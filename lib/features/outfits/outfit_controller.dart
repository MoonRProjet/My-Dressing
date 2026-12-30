import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../wardrobe/clothing_attributes.dart';
import 'outfit.dart';

final outfitControllerProvider = Provider((ref) => OutfitController());

class OutfitController {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _outfitsCollection() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('Utilisateur non connecté');
    return _firestore.collection('users').doc(userId).collection('outfits');
  }

  // Enregistre l'aperçu PNG dans <documents>/outfits/<id>.png
  Future<String> _savePreviewLocally(Uint8List bytes, String outfitId) async {
    final directory = await getApplicationDocumentsDirectory();
    final outfitsDir = Directory('${directory.path}/outfits');
    if (!await outfitsDir.exists()) {
      await outfitsDir.create(recursive: true);
    }
    final file = File('${outfitsDir.path}/$outfitId.png');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<Outfit> saveOutfit({
    Outfit? existing,
    required String name,
    required List<OutfitPiece> pieces,
    Uint8List? previewBytes,
    Set<WeatherType> weathers = const {},
    Warmth? warmth,
    Set<Occasion> occasions = const {},
  }) async {
    final docRef = existing != null
        ? _outfitsCollection().doc(existing.id)
        : _outfitsCollection().doc();
    final outfitId = docRef.id;

    String? previewPath = existing?.previewPath;
    if (previewBytes != null) {
      previewPath = await _savePreviewLocally(previewBytes, outfitId);
    }

    final outfit = Outfit(
      id: outfitId,
      name: name.trim(),
      previewPath: previewPath,
      createdAt: existing?.createdAt ?? DateTime.now(),
      pieces: pieces,
      weathers: weathers,
      warmth: warmth,
      occasions: occasions,
    );

    await docRef.set(outfit.toMap());
    return outfit;
  }

  Future<void> deleteOutfit(Outfit outfit) async {
    await _outfitsCollection().doc(outfit.id).delete();

    final path = outfit.previewPath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}
