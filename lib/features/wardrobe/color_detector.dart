import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'color_family.dart';

// Résultat de la détection : la couleur exacte et sa famille
class DetectedColor {
  final Color color;
  final ColorFamily family;

  const DetectedColor(this.color, this.family);
}

// Part minimale de pixels colorés pour qu'ils décident seuls du résultat.
// En dessous, le vêtement est considéré comme neutre (noir, blanc, gris).
const _minColoredShare = 0.35;

// Analyse la photo et renvoie la couleur dominante, ou null en cas d'échec.
Future<DetectedColor?> detectDominantColor(File imageFile) async {
  try {
    final bytes = await imageFile.readAsBytes();

    // Décode l'image déjà réduite : 64 px de large suffisent et c'est rapide
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final width = image.width;
    final height = image.height;
    image.dispose();
    codec.dispose();
    if (data == null) return null;

    // Pour chaque famille : nombre de pixels et somme des canaux R, G, B
    final counts = <ColorFamily, int>{};
    final sums = <ColorFamily, List<int>>{};

    // On ignore le sixième de chaque bord (fond de la photo)
    for (var y = height ~/ 6; y < height - height ~/ 6; y++) {
      for (var x = width ~/ 6; x < width - width ~/ 6; x++) {
        final i = (y * width + x) * 4; // 4 octets par pixel : R, G, B, A
        final r = data.getUint8(i);
        final g = data.getUint8(i + 1);
        final b = data.getUint8(i + 2);
        final a = data.getUint8(i + 3);
        if (a < 128) continue; // ignore les pixels transparents

        final family = ColorFamily.fromColor(Color.fromARGB(255, r, g, b));
        counts[family] = (counts[family] ?? 0) + 1;
        final sum = sums.putIfAbsent(family, () => [0, 0, 0]);
        sum[0] += r;
        sum[1] += g;
        sum[2] += b;
      }
    }

    if (counts.isEmpty) return null;

    // Pixels colorés = tout ce qui n'est pas noir, blanc ou gris
    final colored = Map.fromEntries(
      counts.entries.where((e) => !e.key.isNeutral),
    );
    final total = counts.values.reduce((a, b) => a + b);
    final coloredTotal = colored.values.fold(0, (a, b) => a + b);

    // Assez de pixels colorés : eux seuls décident. Les ombres, les plis et
    // le fond blanc ne peuvent plus voler la place d'un jean ou d'un pull.
    final pool = coloredTotal / total >= _minColoredShare ? colored : counts;
    final best = pool.entries.reduce((a, b) => a.value >= b.value ? a : b);

    final sum = sums[best.key]!;
    final n = best.value;

    // Couleur exacte : moyenne des seuls pixels de la famille gagnante
    return DetectedColor(
      Color.fromARGB(255, sum[0] ~/ n, sum[1] ~/ n, sum[2] ~/ n),
      best.key,
    );
  } catch (_) {
    // Image illisible : l'ajout du vêtement doit rester possible sans couleur
    return null;
  }
}
