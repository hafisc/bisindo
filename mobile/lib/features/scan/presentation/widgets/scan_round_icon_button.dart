import 'package:flutter/material.dart';

import '../../../../core/constants/app_palette.dart';

/// Tombol ikon bulat di atas gambar kamera.
///
/// Latarnya gelap transparan supaya ikon tetap terbaca di atas warna kamera
/// apa pun, tanpa garis tepi atau bayangan.
class ScanRoundIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const ScanRoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppPalette.scanControlOverlay,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              size: 22,
              color: enabled ? AppPalette.white : AppPalette.white38,
              semanticLabel: tooltip,
            ),
          ),
        ),
      ),
    );
  }
}
