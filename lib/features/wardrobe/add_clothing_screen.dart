import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'clothing_item.dart';
import 'color_detector.dart';
import 'color_dot.dart';
import 'wardrobe_controller.dart';

class AddClothingScreen extends ConsumerStatefulWidget {
  const AddClothingScreen({super.key});

  @override
  ConsumerState<AddClothingScreen> createState() => _AddClothingScreenState();
}

class _AddClothingScreenState extends ConsumerState<AddClothingScreen> {
  File? _selectedImage;
  String _selectedCategory = wardrobeCategories.first;
  final _typeController = TextEditingController();
  bool _isLoading = false;

  // Détection automatique de la couleur : résultat et analyse en cours
  DetectedColor? _detected;
  bool _isDetecting = false;

  @override
  void dispose() {
    _typeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);

    if (pickedFile == null) return;

    final file = File(pickedFile.path);
    setState(() {
      _selectedImage = file;
      _detected = null;
      _isDetecting = true;
    });

    final detected = await detectDominantColor(file);

    // Ignore le résultat si l'écran est fermé ou si une autre photo a été choisie entre-temps
    if (!mounted || _selectedImage?.path != file.path) return;

    setState(() {
      _detected = detected;
      _isDetecting = false;
    });
  }

  Future<void> _save() async {
    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une photo.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Appel de la méthode d'ajout de notre contrôleur Riverpod
      await ref
          .read(wardrobeControllerProvider)
          .addClothingItem(
            imageFile: _selectedImage!,
            category: _selectedCategory,
            type: _typeController.text,
            detectedColor: _detected,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vêtement ajouté avec succès !')),
        );
        Navigator.pop(context); // Retour à la garde-robe
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de l\'enregistrement : $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un vêtement')),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Envoi de la photo et des données...'),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 250,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: _selectedImage != null
                        ? Image.file(_selectedImage!, fit: BoxFit.cover)
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.checkroom,
                                size: 60,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'Aucune photo sélectionnée',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Caméra'),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Galerie'),
                      ),
                    ],
                  ),
                  // Info seulement : la couleur est détectée sans intervention
                  if (_selectedImage != null) ...[
                    const SizedBox(height: 24),
                    _DetectedColorRow(
                      detected: _detected,
                      isDetecting: _isDetecting,
                    ),
                  ],
                  const SizedBox(height: 24),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    items: wardrobeCategories
                        .map(
                          (cat) =>
                              DropdownMenuItem(value: cat, child: Text(cat)),
                        )
                        .toList(),
                    onChanged: (val) =>
                        setState(() => _selectedCategory = val!),
                    decoration: const InputDecoration(
                      labelText: 'Catégorie',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _typeController,
                    decoration: const InputDecoration(
                      labelText: 'Type (ex: T-shirt, Jean)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: _save,
                    child: const Text(
                      'Enregistrer',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// Ligne d'information : pastille de la couleur exacte + famille déduite
class _DetectedColorRow extends StatelessWidget {
  final DetectedColor? detected;
  final bool isDetecting;

  const _DetectedColorRow({required this.detected, required this.isDetecting});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text(
          'Couleur détectée : ',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        if (isDetecting)
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (detected != null) ...[
          ColorDot(color: detected!.color, size: 24),
          const SizedBox(width: 8),
          Text(detected!.family.label),
        ] else
          const Text('non détectée'),
      ],
    );
  }
}
