import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_palette.dart';
import '../../data/repositories/letter_pose_repository.dart';
import 'hand_pose_view.dart';

/// Ilustrasi kecil sebuah gesture. Huruf A–Z memakai gambar abjad BISINDO dari
/// `assets/images/alphabet/`, huruf tanpa gambar memakai kerangka tangan dari
/// dataset. Latar ditentukan pemanggil (lihat [GestureThumbnail.backgroundFor]).
class GestureThumbnail extends ConsumerWidget {
  final String title;
  final bool isLetter;
  final double iconSize;
  final double strokeRatio;

  const GestureThumbnail({
    super.key,
    required this.title,
    required this.isLetter,
    this.iconSize = 40,
    this.strokeRatio = 0.028,
  });

  /// Warna latar yang dipakai Kamus: putih untuk huruf (menyatu dengan latar
  /// gambar abjad), biru muda untuk lainnya.
  static Color backgroundFor({required bool isLetter}) =>
      isLetter ? AppPalette.white : AppPalette.skySoft;

  /// Path gambar abjad untuk satu huruf A–Z, atau null bila bukan huruf tunggal.
  static String? photoFor(String title) {
    final letter = title.trim().toUpperCase();
    if (letter.length != 1) return null;
    final code = letter.codeUnitAt(0);
    if (code < 0x41 || code > 0x5A) return null;
    return 'assets/images/alphabet/${letter.toLowerCase()}.png';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = isLetter ? photoFor(title) : null;
    if (photo != null) {
      return Image.asset(
        photo,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      );
    }

    final poses = isLetter ? ref.watch(letterPosesProvider).valueOrNull : null;
    final pose = poses?[title.toUpperCase()];

    if (pose != null) {
      return HandPoseView(
        pose: pose,
        strokeRatio: strokeRatio,
        showJoints: false,
      );
    }
    return Center(
      child: Icon(
        isLetter ? Icons.back_hand : Icons.sign_language,
        size: iconSize,
        color: isLetter ? AppPalette.orangeLight : AppPalette.blue300,
      ),
    );
  }
}
