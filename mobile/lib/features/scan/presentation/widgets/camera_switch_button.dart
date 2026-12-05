import 'package:flutter/material.dart';

import '../../../../core/constants/app_palette.dart';
import 'scan_round_icon_button.dart';

/// Tombol untuk mengganti antara kamera depan dan belakang.
///
/// Memakai ikon kamera dengan dua panah melingkar, ikon yang lazim dipakai
/// aplikasi kamera dan video call untuk fungsi yang sama.
class CameraSwitchButton extends StatefulWidget {
  final bool isFrontCamera;
  final bool isSwitching;
  final bool isEnabled;
  final VoidCallback onPressed;

  const CameraSwitchButton({
    required this.isFrontCamera,
    required this.isSwitching,
    required this.isEnabled,
    required this.onPressed,
    super.key,
  });

  @override
  State<CameraSwitchButton> createState() => _CameraSwitchButtonState();
}

class _CameraSwitchButtonState extends State<CameraSwitchButton> {
  DateTime _lastTapAt = DateTime.fromMillisecondsSinceEpoch(0);

  void _handleTap() {
    // Debounce: cegah tap beruntun yang memicu race condition saat switch.
    final now = DateTime.now();
    if (now.difference(_lastTapAt).inMilliseconds < 800) return;
    _lastTapAt = now;
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isSwitching) {
      return Container(
        width: 44,
        height: 44,
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          color: AppPalette.scanControlOverlay,
          shape: BoxShape.circle,
        ),
        child: const CircularProgressIndicator(
          strokeWidth: 2,
          color: AppPalette.white,
        ),
      );
    }

    return ScanRoundIconButton(
      icon: Icons.cameraswitch_rounded,
      tooltip: widget.isFrontCamera
          ? 'Ganti ke kamera belakang'
          : 'Ganti ke kamera depan',
      onPressed: widget.isEnabled ? _handleTap : null,
    );
  }
}
