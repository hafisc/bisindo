import 'package:flutter/material.dart';

import '../../../../core/constants/app_palette.dart';
import '../../data/models/prediction_status.dart';

/// Status hubungan ke layanan penerjemah, sengaja dibuat tidak mengganggu.
///
/// Saat terhubung tidak ada yang ditampilkan, supaya layar kamera tetap
/// bersih. Saat menghubungkan tampil penanda kecil, dan saat gagal tampil
/// satu kartu ringkas berisi penyebab dan tombol coba lagi.
class ConnectionStatusIndicator extends StatelessWidget {
  final PredictionStatus status;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const ConnectionStatusIndicator({
    required this.status,
    this.errorMessage,
    this.onRetry,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case PredictionStatus.connecting:
        return const _ConnectingChip();
      case PredictionStatus.error:
        return _ErrorCard(message: errorMessage, onRetry: onRetry);
      case PredictionStatus.ready:
      case PredictionStatus.idle:
        return const SizedBox.shrink();
    }
  }
}

class _ConnectingChip extends StatelessWidget {
  const _ConnectingChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppPalette.scanStatusOverlay,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              color: AppPalette.white70,
            ),
          ),
          SizedBox(width: 8),
          Text(
            'Menyiapkan penerjemah...',
            style: TextStyle(color: AppPalette.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String? message;
  final VoidCallback? onRetry;

  const _ErrorCard({this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      constraints: const BoxConstraints(maxWidth: 360),
      decoration: BoxDecoration(
        color: AppPalette.scanBannerOverlay,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            color: AppPalette.redAccent,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message ?? 'Tidak terhubung. Periksa internet kamu.',
              style: const TextStyle(
                color: AppPalette.white,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: AppPalette.scanConfidenceHigh,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Coba lagi'),
            ),
        ],
      ),
    );
  }
}
