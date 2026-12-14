import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'clothing_form.dart';
import 'clothing_item.dart';
import 'wardrobe_controller.dart';

class EditClothingScreen extends ConsumerStatefulWidget {
  final ClothingItem item;

  const EditClothingScreen({super.key, required this.item});

  @override
  ConsumerState<EditClothingScreen> createState() => _EditClothingScreenState();
}

class _EditClothingScreenState extends ConsumerState<EditClothingScreen> {
  late ClothingFormData _form;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Le formulaire démarre avec les valeurs actuelles du vêtement
    _form = ClothingFormData.fromItem(widget.item);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);

    try {
      await ref
          .read(wardrobeControllerProvider)
          .updateClothingItem(
            widget.item,
            category: _form.category,
            type: _form.type,
            weathers: _form.weathers,
            warmth: _form.warmth,
            occasions: _form.occasions,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la modification : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Modifier le vêtement')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(widget.item.imageUrl),
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox(
                  height: 200,
                  child: Icon(Icons.broken_image, size: 60, color: Colors.grey),
                ),
              ),
            ),
            ClothingForm(
              data: _form,
              onChanged: (form) => setState(() => _form = form),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Enregistrer', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
