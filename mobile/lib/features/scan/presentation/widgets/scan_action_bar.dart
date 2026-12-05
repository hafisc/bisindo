import 'package:flutter/material.dart';

import '../../../../core/constants/app_palette.dart';

/// Panel hasil terjemahan di bagian bawah layar Scan.
///
/// Panel putih biasa: teks hasil di atas, saran kata dari huruf yang sedang
/// dieja, lalu satu baris tombol untuk mengedit teks. Tombol bicara dan salin
/// selalu ada di tempat yang sama, dan hanya aktif bila sudah ada teks.
class ScanActionBar extends StatelessWidget {
  final String resultText;
  final VoidCallback onSpacePressed;
  final VoidCallback onBackspacePressed;
  final VoidCallback onResetPressed;
  final VoidCallback? onSpeakPressed;
  final VoidCallback? onCopyPressed;

  /// Saran kata untuk huruf yang sedang dieja. Kosong bila tidak ada.
  final List<String> suggestions;
  final ValueChanged<String>? onSuggestionSelected;

  const ScanActionBar({
    required this.resultText,
    required this.onSpacePressed,
    required this.onBackspacePressed,
    required this.onResetPressed,
    this.onSpeakPressed,
    this.onCopyPressed,
    this.suggestions = const [],
    this.onSuggestionSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final hasText = resultText.isNotEmpty;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, 16, 20, 12 + bottomInset),
      decoration: const BoxDecoration(
        color: AppPalette.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Hasil terjemahan',
                style: TextStyle(
                  color: AppPalette.gray500,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              _IconAction(
                icon: Icons.volume_up_outlined,
                tooltip: 'Bacakan',
                onPressed: hasText ? onSpeakPressed : null,
              ),
              _IconAction(
                icon: Icons.content_copy_outlined,
                tooltip: 'Salin',
                onPressed: hasText ? onCopyPressed : null,
              ),
            ],
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                hasText ? resultText : 'Peragakan huruf di depan kamera',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: hasText ? AppPalette.darkBlue : AppPalette.gray400,
                  fontSize: hasText ? 26 : 17,
                  fontWeight: hasText ? FontWeight.w600 : FontWeight.w400,
                  letterSpacing: hasText ? 1.5 : 0,
                  height: 1.3,
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 150),
            alignment: Alignment.topCenter,
            child: suggestions.isEmpty
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _SuggestionRow(
                      words: suggestions,
                      onSelected: onSuggestionSelected,
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppPalette.gray200),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _EditButton(
                  icon: Icons.space_bar_rounded,
                  label: 'Spasi',
                  onPressed: onSpacePressed,
                ),
              ),
              Expanded(
                child: _EditButton(
                  icon: Icons.backspace_outlined,
                  label: 'Hapus',
                  onPressed: hasText ? onBackspacePressed : null,
                ),
              ),
              Expanded(
                child: _EditButton(
                  icon: Icons.delete_sweep_outlined,
                  label: 'Bersihkan',
                  onPressed: hasText ? onResetPressed : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  final List<String> words;
  final ValueChanged<String>? onSelected;

  const _SuggestionRow({required this.words, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final word in words)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: AppPalette.blue50,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onSelected == null ? null : () => onSelected!(word),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    child: Text(
                      word,
                      style: const TextStyle(
                        color: AppPalette.blue700,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 22),
      tooltip: tooltip,
      onPressed: onPressed,
      color: AppPalette.gray700,
      disabledColor: AppPalette.gray300,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _EditButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const _EditButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final color = onPressed != null ? AppPalette.gray700 : AppPalette.gray300;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
