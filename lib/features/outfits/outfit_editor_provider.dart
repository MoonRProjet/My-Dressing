import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'outfit.dart';

// État immuable de l'éditeur de tenue (calques, sélection et historique annuler/rétablir)
class OutfitEditorState {
  final List<OutfitPiece> pieces;
  final String? selectedPieceId;
  final List<List<OutfitPiece>> undoStack;
  final List<List<OutfitPiece>> redoStack;
  final bool blendMultiply;

  const OutfitEditorState({
    this.pieces = const [],
    this.selectedPieceId,
    this.undoStack = const [],
    this.redoStack = const [],
    this.blendMultiply = false,
  });

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  OutfitPiece? get selectedPiece {
    if (selectedPieceId == null) return null;
    return pieces.where((p) => p.id == selectedPieceId).firstOrNull;
  }

  // Pièces triées du fond vers le premier plan
  List<OutfitPiece> get sortedPieces {
    final copy = [...pieces]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    return copy;
  }

  OutfitEditorState copyWith({
    List<OutfitPiece>? pieces,
    String? selectedPieceId,
    bool clearSelection = false,
    List<List<OutfitPiece>>? undoStack,
    List<List<OutfitPiece>>? redoStack,
    bool? blendMultiply,
  }) {
    return OutfitEditorState(
      pieces: pieces ?? this.pieces,
      selectedPieceId: clearSelection
          ? null
          : (selectedPieceId ?? this.selectedPieceId),
      undoStack: undoStack ?? this.undoStack,
      redoStack: redoStack ?? this.redoStack,
      blendMultiply: blendMultiply ?? this.blendMultiply,
    );
  }
}

class OutfitEditorNotifier extends Notifier<OutfitEditorState> {
  static const _maxHistory = 30;
  int _nextId = 1;

  @override
  OutfitEditorState build() => const OutfitEditorState();

  String _generateId() => 'p_${DateTime.now().microsecondsSinceEpoch}_${_nextId++}';

  // Normalise les zIndex de 0 à n-1 en gardant l'ordre relatif
  List<OutfitPiece> _normalizeZ(List<OutfitPiece> list) {
    final sorted = [...list]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    return [
      for (var i = 0; i < sorted.length; i++) sorted[i].copyWith(zIndex: i),
    ];
  }

  List<List<OutfitPiece>> _pushUndo(List<OutfitPiece> snapshot) {
    final next = [...state.undoStack, snapshot];
    if (next.length > _maxHistory) {
      return next.sublist(next.length - _maxHistory);
    }
    return next;
  }

  void load(List<OutfitPiece> pieces) {
    state = OutfitEditorState(pieces: _normalizeZ(pieces));
  }

  void addItem(String itemId) {
    // Léger décalage pour éviter que deux ajouts successifs se masquent totalement
    final offset = (state.pieces.length % 5) * 0.03 - 0.06;
    final piece = OutfitPiece(
      id: _generateId(),
      itemId: itemId,
      x: (0.5 + offset).clamp(0.15, 0.85),
      y: (0.5 + offset).clamp(0.15, 0.85),
      zIndex: state.pieces.length,
    );
    state = state.copyWith(
      pieces: _normalizeZ([...state.pieces, piece]),
      selectedPieceId: piece.id,
      undoStack: _pushUndo(state.pieces),
      redoStack: const [],
    );
  }

  void select(String? pieceId) {
    state = state.copyWith(
      selectedPieceId: pieceId,
      clearSelection: pieceId == null,
    );
  }

  // Enregistre l'état courant avant un geste continu (déplacement / zoom / rotation)
  void beginTransform() {
    state = state.copyWith(
      undoStack: _pushUndo(state.pieces),
      redoStack: const [],
    );
  }

  void updatePieceTransform(
    String pieceId, {
    required double x,
    required double y,
    required double scale,
    required double rotation,
  }) {
    final next = [
      for (final p in state.pieces)
        if (p.id == pieceId)
          p.copyWith(
            x: x.clamp(0.05, 0.95),
            y: y.clamp(0.05, 0.95),
            scale: scale.clamp(0.4, 2.5),
            rotation: rotation,
          )
        else
          p,
    ];
    state = state.copyWith(pieces: next);
  }

  void bringSelectedToFront() {
    final id = state.selectedPieceId;
    if (id == null) return;
    final maxZ = state.pieces.fold(0, (m, p) => p.zIndex > m ? p.zIndex : m);
    final next = [
      for (final p in state.pieces)
        if (p.id == id) p.copyWith(zIndex: maxZ + 1) else p,
    ];
    state = state.copyWith(
      pieces: _normalizeZ(next),
      undoStack: _pushUndo(state.pieces),
      redoStack: const [],
    );
  }

  void sendSelectedToBack() {
    final id = state.selectedPieceId;
    if (id == null) return;
    final minZ = state.pieces.fold(0, (m, p) => p.zIndex < m ? p.zIndex : m);
    final next = [
      for (final p in state.pieces)
        if (p.id == id) p.copyWith(zIndex: minZ - 1) else p,
    ];
    state = state.copyWith(
      pieces: _normalizeZ(next),
      undoStack: _pushUndo(state.pieces),
      redoStack: const [],
    );
  }

  void duplicateSelected() {
    final selected = state.selectedPiece;
    if (selected == null) return;
    final copy = selected.copyWith(
      id: _generateId(),
      x: (selected.x + 0.05).clamp(0.1, 0.9),
      y: (selected.y + 0.05).clamp(0.1, 0.9),
      zIndex: state.pieces.length,
    );
    state = state.copyWith(
      pieces: _normalizeZ([...state.pieces, copy]),
      selectedPieceId: copy.id,
      undoStack: _pushUndo(state.pieces),
      redoStack: const [],
    );
  }

  void removeSelected() {
    final id = state.selectedPieceId;
    if (id == null) return;
    final next = state.pieces.where((p) => p.id != id).toList();
    state = state.copyWith(
      pieces: _normalizeZ(next),
      clearSelection: true,
      undoStack: _pushUndo(state.pieces),
      redoStack: const [],
    );
  }

  void toggleBlendMultiply() {
    state = state.copyWith(blendMultiply: !state.blendMultiply);
  }

  void undo() {
    if (!state.canUndo) return;
    final previous = state.undoStack.last;
    final remainingUndo = state.undoStack.sublist(0, state.undoStack.length - 1);
    final stillSelected = previous.any((p) => p.id == state.selectedPieceId);
    state = state.copyWith(
      pieces: previous,
      clearSelection: !stillSelected,
      undoStack: remainingUndo,
      redoStack: [...state.redoStack, state.pieces],
    );
  }

  void redo() {
    if (!state.canRedo) return;
    final next = state.redoStack.last;
    final remainingRedo = state.redoStack.sublist(0, state.redoStack.length - 1);
    final stillSelected = next.any((p) => p.id == state.selectedPieceId);
    state = state.copyWith(
      pieces: next,
      clearSelection: !stillSelected,
      undoStack: [...state.undoStack, state.pieces],
      redoStack: remainingRedo,
    );
  }
}

final outfitEditorProvider =
    NotifierProvider<OutfitEditorNotifier, OutfitEditorState>(
      OutfitEditorNotifier.new,
    );
