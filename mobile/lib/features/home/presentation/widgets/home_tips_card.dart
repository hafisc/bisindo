import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/constants/app_palette.dart';
import '../../../../core/constants/app_strings.dart';

/// Kartu "Tips Hari Ini" di bagian bawah Beranda. Isinya berganti setiap
/// hari dari [AppStrings.homeTips]; panah hanya tampil bila [onTap] diisi.
class HomeTipsCard extends StatelessWidget {
  final VoidCallback? onTap;

  /// Tanggal penentu tips. Kosong berarti hari ini (diisi saat pengujian).
  final DateTime? date;

  const HomeTipsCard({super.key, this.onTap, this.date});

  /// Tips untuk [date]: sama sepanjang hari, berganti keesokan harinya.
  static String tipFor(DateTime date) {
    final day = DateTime.utc(date.year, date.month, date.day);
    final dayNumber = day.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    return AppStrings.homeTips[dayNumber % AppStrings.homeTips.length];
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppPalette.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 100),
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppPalette.amber50, AppPalette.amber100],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.amberBorder, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: AppPalette.shadowAmber,
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              SvgPicture.asset(
                'assets/icons/ic_tips_bulb.svg',
                width: 42,
                height: 42,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppStrings.homeTipsTitle,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.darkBlue,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tipFor(date ?? DateTime.now()),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        height: 1.65,
                        color: AppPalette.gray800,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 24,
                  color: AppPalette.amberDark,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
