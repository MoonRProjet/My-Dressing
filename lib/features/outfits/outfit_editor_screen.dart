import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../wardrobe/clothing_attributes.dart';
import '../wardrobe/clothing_item.dart';
import '../wardrobe/wardrobe_provider.dart';
import 'outfit.dart';
import 'outfit_controller.dart';
import 'outfit_editor_provider.dart';
import 'outfit_wardrobe_picker.dart';

class OutfitEditorScreen extends ConsumerStatefulWidget {
  final Outfit? initialOutfit;

  const OutfitEditorScreen({super.key, this.initialOutfit});

  @override
  ConsumerState<OutfitEditorScreen> createState() => _OutfitEditorScreenState();
}

class _OutfitEditorScreenState extends ConsumerState<OutfitEditorScreen> {
  final _canvasKey = GlobalKey();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Charge la tenue après le premier build pour ne pas modifier un provider dans initState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(outfitEditorProvider.notifier)
          .load(widget.initialOutfit?.pieces ?? const []);
    });
  }

  Future<Uint8List?> _captureCanvasPng() async {
    // Retire la bordure de sélection avant la capture
    ref.read(outfitEditorProvider.notifier).select(null);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return null;

    final boundary =
        _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return byteData?.buffer.asUint8List();
  }

  Future<void> _save() async {
    final editorState = ref.read(outfitEditorProvider);
    if (editorState.pieces.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ajoute au moins un vêtement avant d’enregistrer.'),
        ),
      );
      return;
    }

    // Calcule les attributs par défaut à partir des vêtements présents sur le canvas
    final wardrobe = ref.read(wardrobeStreamProvider).value ?? const [];
    final itemById = {for (final i in wardrobe) i.id: i};
    final usedItems = [
      for (final p in editorState.pieces)
        if (itemById[p.itemId] != null) itemById[p.itemId]!,
    ];

    final existing = widget.initialOutfit;
    final suggested = suggestOutfitAttributes(usedItems);

    final details = await showDialog<_SaveOutfitDetails>(
      context: context,
      builder: (_) => _SaveOutfitDialog(
        initialName: existing?.name ?? '',
        initialWeathers: existing?.weathers ?? suggested.weathers,
        initialWarmth: existing?.warmth ?? suggested.warmth,
        initialOccasions: existing?.occasions ?? suggested.occasions,
      ),
    );
    if (details == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      final previewBytes = await _captureCanvasPng();
      final saved = await ref
          .read(outfitControllerProvider)
          .saveOutfit(
            existing: existing,
            name: details.name,
            pieces: ref.read(outfitEditorProvider).pieces,
            previewBytes: previewBytes,
            weathers: details.weathers,
            warmth: details.warmth,
            occasions: details.occasions,
          );

      // Vide le cache image pour que l'aperçu mis à jour s'affiche immédiatement
      if (saved.previewPath != null) {
        await FileImage(File(saved.previewPath!)).evict();
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tenue « ${saved.name} » enregistrée.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(outfitEditorProvider);
    final notifier = ref.read(outfitEditorProvider.notifier);
    final wardrobe = ref.watch(wardrobeStreamProvider).value ?? const [];
    final itemById = {for (final i in wardrobe) i.id: i};

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialOutfit?.name ?? 'Nouvelle tenue'),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            tooltip: 'Annuler',
            onPressed: editor.canUndo ? notifier.undo : null,
          ),
          IconButton(
            icon: const Icon(Icons.redo),
            tooltip: 'Rétablir',
            onPressed: editor.canRedo ? notifier.redo : null,
          ),
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            tooltip: 'Enregistrer',
            onPressed: _isSaving ? null : _save,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: RepaintBoundary(
                  key: _canvasKey,
                  child: Container(
                    color: const Color(0xFFF6F6F6),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => notifier.select(null),
                          child: Stack(
                            clipBehavior: Clip.hardEdge,
                            children: [
                              if (editor.pieces.isEmpty)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                      'Appuie sur « Ajouter » pour placer des vêtements.\nDéplace à un doigt, agrandis et tourne à deux doigts.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ),
                                ),
                              for (final piece in editor.sortedPieces)
                                _DraggablePiece(
                                  key: ValueKey(piece.id),
                                  piece: piece,
                                  item: itemById[piece.itemId],
                                  canvasSize: size,
                                  selected: piece.id == editor.selectedPieceId,
                                  blendMultiply: editor.blendMultiply,
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          _EditorToolbar(
            hasSelection: editor.selectedPiece != null,
            blendMultiply: editor.blendMultiply,
            onAdd: () => showOutfitWardrobePicker(context),
            onBringToFront: notifier.bringSelectedToFront,
            onSendToBack: notifier.sendSelectedToBack,
            onDuplicate: notifier.duplicateSelected,
            onRemove: notifier.removeSelected,
            onToggleBlend: notifier.toggleBlendMultiply,
          ),
        ],
      ),
    );
  }
}

// Une pièce manipulable sur le canvas : déplacement, zoom et rotation.
class _DraggablePiece extends ConsumerStatefulWidget {
  final OutfitPiece piece;
  final ClothingItem? item;
  final Size canvasSize;
  final bool selected;
  final bool blendMultiply;

  const _DraggablePiece({
    super.key,
    required this.piece,
    required this.item,
    required this.canvasSize,
    required this.selected,
    required this.blendMultiply,
  });

  @override
  ConsumerState<_DraggablePiece> createState() => _DraggablePieceState();
}

class _DraggablePieceState extends ConsumerState<_DraggablePiece> {
  static const _baseSize = 140.0;

  double _startScale = 1.0;
  double _startRotation = 0.0;
  double _currentX = 0.5;
  double _currentY = 0.5;

  @override
  Widget build(BuildContext context) {
    final piece = widget.piece;
    final left = piece.x * widget.canvasSize.width - _baseSize / 2;
    final top = piece.y * widget.canvasSize.height - _baseSize / 2;
    final primary = Theme.of(context).colorScheme.primary;

    return Positioned(
      left: left,
      top: top,
      width: _baseSize,
      height: _baseSize,
      child: GestureDetector(
        onTap: () =>
            ref.read(outfitEditorProvider.notifier).select(widget.piece.id),
        onScaleStart: (_) {
          final notifier = ref.read(outfitEditorProvider.notifier);
          notifier.select(widget.piece.id);
          notifier.beginTransform();
          _startScale = widget.piece.scale;
          _startRotation = widget.piece.rotation;
          _currentX = widget.piece.x;
          _currentY = widget.piece.y;
        },
        onScaleUpdate: (details) {
          if (widget.canvasSize.width == 0 || widget.canvasSize.height == 0) {
            return;
          }
          _currentX += details.focalPointDelta.dx / widget.canvasSize.width;
          _currentY += details.focalPointDelta.dy / widget.canvasSize.height;
          ref
              .read(outfitEditorProvider.notifier)
              .updatePieceTransform(
                widget.piece.id,
                x: _currentX,
                y: _currentY,
                scale: _startScale * details.scale,
                rotation: _startRotation + details.rotation,
              );
        },
        child: Transform.rotate(
          angle: piece.rotation,
          child: Transform.scale(
            scale: piece.scale,
            child: Container(
              decoration: widget.selected
                  ? BoxDecoration(
                      border: Border.all(color: primary, width: 2),
                      borderRadius: BorderRadius.circular(10),
                    )
                  : null,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _PieceContent(
                  item: widget.item,
                  blendMultiply: widget.blendMultiply,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PieceContent extends StatelessWidget {
  final ClothingItem? item;
  final bool blendMultiply;

  const _PieceContent({required this.item, required this.blendMultiply});

  @override
  Widget build(BuildContext context) {
    final current = item;
    if (current == null) {
      // Le vêtement référencé a été supprimé de la garde-robe
      return Container(
        color: Colors.grey.shade200,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.broken_image, color: Colors.grey, size: 32),
            SizedBox(height: 4),
            Text(
              'Supprimé',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    final image = Image.file(
      File(current.imageUrl),
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Container(
        color: Colors.grey.shade200,
        child: const Icon(Icons.broken_image, color: Colors.grey, size: 36),
      ),
    );
    return blendMultiply ? _MultiplyBlend(child: image) : image;
  }
}

// Applique BlendMode.multiply avec le fond du canvas : le blanc devient transparent.
class _MultiplyBlend extends SingleChildRenderObjectWidget {
  const _MultiplyBlend({super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMultiplyBlend();
}

class _RenderMultiplyBlend extends RenderProxyBox {
  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    context.canvas.saveLayer(
      offset & size,
      Paint()..blendMode = BlendMode.multiply,
    );
    context.paintChild(child!, offset);
    context.canvas.restore();
  }
}

class _EditorToolbar extends StatelessWidget {
  final bool hasSelection;
  final bool blendMultiply;
  final VoidCallback onAdd;
  final VoidCallback onBringToFront;
  final VoidCallback onSendToBack;
  final VoidCallback onDuplicate;
  final VoidCallback onRemove;
  final VoidCallback onToggleBlend;

  const _EditorToolbar({
    required this.hasSelection,
    required this.blendMultiply,
    required this.onAdd,
    required this.onBringToFront,
    required this.onSendToBack,
    required this.onDuplicate,
    required this.onRemove,
    required this.onToggleBlend,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Material(
        elevation: 4,
        child: SizedBox(
          height: 64,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Fondu blanc'),
                selected: blendMultiply,
                onSelected: (_) => onToggleBlend(),
              ),
              if (hasSelection) ...[
                const VerticalDivider(width: 20),
                IconButton(
                  tooltip: 'Premier plan',
                  icon: const Icon(Icons.flip_to_front),
                  onPressed: onBringToFront,
                ),
                IconButton(
                  tooltip: 'Arrière-plan',
                  icon: const Icon(Icons.flip_to_back),
                  onPressed: onSendToBack,
                ),
                IconButton(
                  tooltip: 'Dupliquer',
                  icon: const Icon(Icons.copy),
                  onPressed: onDuplicate,
                ),
                IconButton(
                  tooltip: 'Supprimer',
                  icon: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: onRemove,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveOutfitDetails {
  final String name;
  final Set<WeatherType> weathers;
  final Warmth? warmth;
  final Set<Occasion> occasions;

  const _SaveOutfitDetails({
    required this.name,
    required this.weathers,
    required this.warmth,
    required this.occasions,
  });
}

// Boîte d'enregistrement : nom + attributs pré-remplis et modifiables.
class _SaveOutfitDialog extends StatefulWidget {
  final String initialName;
  final Set<WeatherType> initialWeathers;
  final Warmth? initialWarmth;
  final Set<Occasion> initialOccasions;

  const _SaveOutfitDialog({
    required this.initialName,
    required this.initialWeathers,
    required this.initialWarmth,
    required this.initialOccasions,
  });

  @override
  State<_SaveOutfitDialog> createState() => _SaveOutfitDialogState();
}

class _SaveOutfitDialogState extends State<_SaveOutfitDialog> {
  late final TextEditingController _nameController;
  late Set<WeatherType> _weathers;
  Warmth? _warmth;
  late Set<Occasion> _occasions;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _weathers = {...widget.initialWeathers};
    _warmth = widget.initialWarmth;
    _occasions = {...widget.initialOccasions};
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _confirm() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(
      context,
      _SaveOutfitDetails(
        name: name,
        weathers: _weathers,
        warmth: _warmth,
        occasions: _occasions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enregistrer la tenue'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nom de la tenue',
                hintText: 'Ex. Bureau printemps',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _confirm(),
            ),
            const SizedBox(height: 16),
            const Text('Météo', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final w in WeatherType.values)
                  FilterChip(
                    avatar: Icon(w.icon, size: 16),
                    label: Text(w.label),
                    selected: _weathers.contains(w),
                    onSelected: (_) =>
                        setState(() => _weathers = toggled(_weathers, w)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Température',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final warmth in Warmth.values)
                  ChoiceChip(
                    label: Text(warmth.label),
                    selected: _warmth == warmth,
                    onSelected: (sel) =>
                        setState(() => _warmth = sel ? warmth : null),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Occasions',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final o in Occasion.values)
                  FilterChip(
                    avatar: Icon(o.icon, size: 16),
                    label: Text(o.label),
                    selected: _occasions.contains(o),
                    onSelected: (_) =>
                        setState(() => _occasions = toggled(_occasions, o)),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _confirm, child: const Text('Enregistrer')),
      ],
    );
  }
}
