import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/constants/app_palette.dart';
import '../../../../core/router/app_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/avatar_actions.dart';
import '../widgets/change_password_dialog.dart';
import '../widgets/logout_dialog.dart';
import '../widgets/profile_avatar.dart';

const List<String> _bulan = <String>[
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _formatTanggal(DateTime date) =>
    '${date.day} ${_bulan[date.month - 1]} ${date.year}';

/// Halaman Profil.
///
/// Mengikuti gaya Beranda: latar abu muda, kartu putih bersudut lembut, dan
/// ikon berwarna di dalam kotak. Identitas pengguna ada di kartu paling atas,
/// lalu menu dikelompokkan menjadi Akun, Aplikasi, dan tombol keluar.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileNotifierProvider);
    final profile = state.profile;
    final user = ref.watch(currentUserProvider);
    final hasPassword = user?.hasPassword ?? false;
    final isGoogleUser = user?.isGoogleUser ?? false;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppPalette.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppPalette.lightGray,
        body: SafeArea(
          bottom: false,
          child: state.isLoading && profile.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: AppPalette.primary),
                )
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    8,
                    20,
                    24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Profil',
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.darkBlue,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _IdentityCard(
                        name: profile.displayName,
                        email: profile.email.isEmpty ? '-' : profile.email,
                        avatarUrl: profile.avatarUrl,
                        isUploadingAvatar: state.isUploadingAvatar,
                        signInLabel:
                            isGoogleUser ? 'Masuk dengan Google' : 'Masuk dengan email',
                        joinedLabel: profile.joinedAt == null
                            ? null
                            : 'Bergabung ${_formatTanggal(profile.joinedAt!)}',
                        onAvatarTap: () => showAvatarPicker(context, ref),
                      ),
                      if (state.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        _ErrorBanner(message: state.errorMessage!),
                      ],
                      const SizedBox(height: 24),
                      const _SectionLabel('Akun'),
                      _MenuGroup(
                        children: [
                          _MenuRow(
                            icon: Icons.person_outline_rounded,
                            tileColor: AppPalette.blueTile,
                            iconColor: AppPalette.primary,
                            title: 'Edit Profil',
                            subtitle: 'Nama dan foto profil',
                            onTap: () => context.push(AppRoutes.editProfile),
                          ),
                          _MenuRow(
                            icon: Icons.lock_outline_rounded,
                            tileColor: AppPalette.amberTile,
                            iconColor: AppPalette.yellow,
                            title: hasPassword ? 'Ganti Password' : 'Buat Password',
                            subtitle: hasPassword
                                ? 'Perbarui password akunmu'
                                : 'Agar bisa masuk dengan email juga',
                            onTap: () => ChangePasswordDialog.show(
                              context,
                              hasPassword: hasPassword,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const _SectionLabel('Aplikasi'),
                      _MenuGroup(
                        children: [
                          _MenuRow(
                            icon: Icons.notifications_none_rounded,
                            tileColor: AppPalette.purpleSoft,
                            iconColor: AppPalette.purple,
                            title: 'Notifikasi',
                            onTap: () => context.push(AppRoutes.notifications),
                          ),
                          _MenuRow(
                            icon: Icons.description_outlined,
                            tileColor: AppPalette.gray100,
                            iconColor: AppPalette.gray600,
                            title: 'Syarat & Ketentuan',
                            onTap: () => context.push(AppRoutes.terms),
                          ),
                          _MenuRow(
                            icon: Icons.shield_outlined,
                            tileColor: AppPalette.gray100,
                            iconColor: AppPalette.gray600,
                            title: 'Kebijakan Privasi',
                            onTap: () => context.push(AppRoutes.privacy),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _MenuGroup(
                        children: [
                          _MenuRow(
                            icon: Icons.logout_rounded,
                            tileColor: AppPalette.redSoft,
                            iconColor: AppPalette.coral,
                            title: 'Keluar',
                            titleColor: AppPalette.coral,
                            showChevron: false,
                            onTap: () => _logout(context, ref),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final confirmed = await LogoutDialog.show(context);
    if (!confirmed || !context.mounted) return;
    final ok = await ref.read(profileNotifierProvider.notifier).logout();
    if (ok && context.mounted) context.go(AppRoutes.login);
  }
}

BoxDecoration get _cardDecoration => BoxDecoration(
      color: AppPalette.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppPalette.gray100),
      boxShadow: const [
        BoxShadow(
          color: AppPalette.shadowSoft,
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    );

class _IdentityCard extends StatelessWidget {
  final String name;
  final String email;
  final String? avatarUrl;
  final bool isUploadingAvatar;
  final String signInLabel;
  final String? joinedLabel;
  final VoidCallback onAvatarTap;

  const _IdentityCard({
    required this.name,
    required this.email,
    required this.avatarUrl,
    required this.isUploadingAvatar,
    required this.signInLabel,
    required this.joinedLabel,
    required this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration,
      child: Column(
        children: [
          Row(
            children: [
              ProfileAvatar(
                avatarUrl: avatarUrl,
                size: 68,
                isLoading: isUploadingAvatar,
                onTap: onAvatarTap,
                badge: const ProfileAvatarEditBadge(size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: AppPalette.darkBlue,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: AppPalette.gray500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppPalette.gray100),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      signInLabel,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppPalette.gray700,
                      ),
                    ),
                    if (joinedLabel != null)
                      Text(
                        joinedLabel!,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          color: AppPalette.gray400,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppPalette.darkBlue,
        ),
      ),
    );
  }
}

/// Satu kartu putih berisi beberapa baris menu yang dipisah garis tipis.
class _MenuGroup extends StatelessWidget {
  final List<Widget> children;

  const _MenuGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _cardDecoration,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Material(
          color: AppPalette.transparent,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    indent: 68,
                    color: AppPalette.gray100,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final Color tileColor;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Color titleColor;
  final bool showChevron;
  final VoidCallback? onTap;

  const _MenuRow({
    required this.icon,
    required this.tileColor,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.titleColor = AppPalette.darkBlue,
    this.showChevron = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: tileColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppPalette.gray500,
                      ),
                    ),
                ],
              ),
            ),
            if (onTap != null && showChevron)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppPalette.gray400,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppPalette.redSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.redBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppPalette.coral,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: AppPalette.coral,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
