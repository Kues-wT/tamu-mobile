import 'package:flutter/material.dart';
import '../theme.dart';

/// The TAMU logo as a rounded tile, the same picture as the phone's app icon.
/// The name "TAMU" is always written next to it, so screen readers skip it.
class TamuLogo extends StatelessWidget {
  final double size;

  const TamuLogo({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.24);
    return Container(
      width: size,
      height: size,
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: TamuColors.line),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          'assets/logo/tamu_logo.png',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
