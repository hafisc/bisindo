import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/constants/app_palette.dart';
import '../../../../core/router/app_router.dart';
import '../providers/auth_provider.dart';

/// Halaman setelah daftar dengan email/password.
///
/// Pengguna cukup membuka email dan mengklik link verifikasi. Halaman ini
/// memeriksa statusnya sendiri setiap beberapa detik dan setiap kali aplikasi
/// kembali dibuka, lalu langsung masuk ke Beranda begitu email terverifikasi.
class EmailVerificationPage extends ConsumerStatefulWidget {
  final String email;
  final String password;

  const EmailVerificationPage({
    super.key,
    required this.email,
    required this.password,
  });

  @override
  ConsumerState<EmailVerificationPage> createState() =>
      _EmailVerificationPageState();
}

class _EmailVerificationPageState extends ConsumerState<EmailVerificationPage>
    with WidgetsBindingObserver {
  static const _emailChannel = MethodChannel('com.bisindo/email');
  static const _pollInterval = Duration(seconds: 4);

  Timer? _pollTimer;
  Timer? _cooldownTimer;
  int _cooldownSeconds = 60;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Email pertama baru saja dikirim saat daftar, jadi tombol kirim ulang
    // langsung ditahan 60 detik.
    _startCooldown();
    Future.microtask(() {
      ref.read(emailVerificationProvider.notifier).reset();
      _check();
    });
    _pollTimer = Timer.periodic(_pollInterval, (_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kembali dari aplikasi email: periksa saat itu juga.
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (_leaving || !mounted) return;
    final verified = await ref
        .read(emailVerificationProvider.notifier)
        .checkSilently(email: widget.email, password: widget.password);
    if (!verified || _leaving || !mounted) return;

    _leaving = true;
    _pollTimer?.cancel();
    HapticFeedback.lightImpact();
    // Beri waktu sebentar supaya tanda centang sempat terlihat.
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (mounted) context.go(AppRoutes.home);
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    _cooldownSeconds = 60;
    if (mounted) setState(() {});
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _cooldownSeconds--);
      if (_cooldownSeconds <= 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    await ref
        .read(emailVerificationProvider.notifier)
        .resendEmail(email: widget.email, password: widget.password);
    _startCooldown();
  }

  Future<void> _openEmailApp() async {
    bool opened = false;
    try {
      opened = await _emailChannel.invokeMethod<bool>('openEmailApp') ?? false;
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      opened = false;
    }
    if (!opened && mounted) {
      _snack('Aplikasi email tidak ditemukan. Buka email lewat browser.',
          AppPalette.gray800);
    }
  }

  void _snack(String text, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text, style: GoogleFonts.poppins(fontSize: 13)),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(emailVerificationProvider);

    ref.listen<EmailVerificationState>(emailVerificationProvider, (prev, next) {
      if (next.message == null || next.isVerified) return;
      final sent = next.message!.contains('dikirim');
      _snack(next.message!, sent ? AppPalette.teal : AppPalette.coral);
    });

    final body = GoogleFonts.poppins(
      fontSize: 15,
      height: 1.6,
      color: AppPalette.gray600,
    );
    final link = GoogleFonts.poppins(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppPalette.primary,
    );
    final canResend =
        _cooldownSeconds <= 0 && !state.isSending && !state.isVerified;

    return Scaffold(
      backgroundColor: AppPalette.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 4, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Transform.translate(
                offset: const Offset(-12, 0),
                child: IconButton(
                  onPressed: () => context.go(AppRoutes.login),
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: AppPalette.darkBlue,
                  tooltip: 'Kembali ke halaman masuk',
                ),
              ),
              const SizedBox(height: 40),
              Text(
                state.isVerified
                    ? 'Email terverifikasi'
                    : 'Link verifikasi\nsudah dikirim',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.darkBlue,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 16),
              Text('Kami mengirimkannya ke', style: body),
              Text(
                widget.email,
                style: body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppPalette.darkBlue,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                state.isVerified
                    ? 'Sebentar, kamu sedang diarahkan ke Beranda.'
                    : 'Buka email tersebut dan klik link di dalamnya. '
                        'Setelah itu kamu langsung masuk, tidak perlu '
                        'kembali menekan apa pun.',
                style: body,
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: state.isVerified
                        ? const Icon(Icons.check_rounded,
                            size: 16, color: AppPalette.success)
                        : const CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: AppPalette.gray400,
                          ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    state.isVerified ? 'Berhasil' : 'Menunggu verifikasi',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: state.isVerified
                          ? AppPalette.success
                          : AppPalette.gray400,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: state.isVerified ? null : _openEmailApp,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.primary,
                    disabledBackgroundColor: AppPalette.gray200,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Buka email',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Tidak ada di kotak masuk? Cek folder Spam.',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppPalette.gray400,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  GestureDetector(
                    onTap: canResend ? _resend : null,
                    child: Text(
                      state.isSending
                          ? 'Mengirim…'
                          : _cooldownSeconds > 0
                              ? 'Kirim ulang dalam ${_cooldownSeconds}s'
                              : 'Kirim ulang',
                      style: link.copyWith(
                        color:
                            canResend ? AppPalette.primary : AppPalette.gray400,
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  GestureDetector(
                    onTap: () => context.go(AppRoutes.register),
                    child: Text('Ganti email', style: link),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
