import 'package:flutter/material.dart';

// Petite pastille ronde montrant une couleur exacte
class ColorDot extends StatelessWidget {
  final Color color;
  final double size;

  const ColorDot({super.key, required this.color, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        // Contour discret : une pastille blanche reste visible sur fond blanc
        border: Border.all(color: Colors.black26),
      ),
    );
  }
}
