import 'package:flutter/material.dart';

import '../../../../core/constants/app_palette.dart';

/// Penanda di atas kamera: petunjuk saat belum ada tangan, atau huruf yang
/// sedang terbaca beserta tingkat keyakinannya.
class DetectionInfoOverlay extends StatelessWidget {
  final String letter;
  final double confidence;

  const DetectionInfoOverlay({
    required this.letter,
    required this.confidence,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final isWaiting = letter == '-';

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppPalette.scanControlOverlay,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: isWaiting
            ? const [
                Text(
                  'Arahkan tangan ke kamera',
                  style: TextStyle(
                    color: AppPalette.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ]
            : [
                Text(
                  letter,
                  style: const TextStyle(
                    color: AppPalette.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(confidence * 100).round()}%',
                  style: TextStyle(
                    color: confidence >= 0.6
                        ? AppPalette.white70
                        : AppPalette.amber,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
      ),
    );
  }
}
