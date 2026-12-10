// Widget test halaman autentikasi: validasi formulir, pesan galat, dan
// navigasi onboarding. Firebase diganti repository palsu.
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bisindo_translator/core/errors/failures.dart';
import 'package:bisindo_translator/core/router/app_router.dart';
import 'package:bisindo_translator/features/auth/domain/entities/user_entity.dart';
import 'package:bisindo_translator/features/auth/domain/repositories/auth_repository.dart';
import 'package:bisindo_translator/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:bisindo_translator/features/auth/presentation/pages/login_page.dart';
import 'package:bisindo_translator/features/auth/presentation/pages/onboarding_page.dart';
import 'package:bisindo_translator/features/auth/presentation/pages/register_page.dart';
import 'package:bisindo_translator/features/auth/presentation/providers/auth_provider.dart';

class _FakeAuth implements AuthRepository {
  int loginDipanggil = 0;
  int registerDipanggil = 0;
  String? emailReset;

  @override
  UserEntity? get currentUser => null;
  @override
  Stream<UserEntity?> get authStateChanges => const Stream.empty();

  @override
  Future<Either<Failure, UserEntity>> loginWithEmail({required String email, required String password}) async {
    loginDipanggil++;
    return const Left(WrongPasswordFailure());
  }

  @override
  Future<Either<Failure, UserEntity>> registerWithEmail({required String name, required String email, required String password}) async {
    registerDipanggil++;
    return const Left(ServerFailure('gagal uji'));
  }

  @override
  Future<Either<Failure, void>> sendPasswordReset({required String email}) async {
    emailReset = email;
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Lebar 480 dp: font Ahem di lingkungan test lebih lebar dari Poppins, dan pada
// 400 dp baris tombol Google melebar 32 piksel (dicatat sebagai temuan).
void _layarPonsel(WidgetTester tester) {
  tester.view.physicalSize = const Size(1440, 4000);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<_FakeAuth> _pasang(WidgetTester tester, Widget halaman) async {
  _layarPonsel(tester);
  final repo = _FakeAuth();
  await tester.pumpWidget(ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(home: halaman),
  ));
  await tester.pumpAndSettle();
  return repo;
}

Finder _kolom(int i) => find.byType(TextFormField).at(i);

Future<void> _ketuk(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Halaman Masuk', () {
    testWidgets('kolom kosong menampilkan dua pesan validasi dan tidak memanggil login', (tester) async {
      final repo = await _pasang(tester, const LoginPage());
      await _ketuk(tester, 'Masuk');
      expect(find.text('Email tidak boleh kosong'), findsOneWidget);
      expect(find.text('Password tidak boleh kosong'), findsOneWidget);
      expect(repo.loginDipanggil, 0);
    });

    testWidgets('password salah menampilkan pesan dari server', (tester) async {
      final repo = await _pasang(tester, const LoginPage());
      await tester.enterText(_kolom(0), 'uji@contoh.com');
      await tester.enterText(_kolom(1), 'salah123');
      await _ketuk(tester, 'Masuk');
      expect(repo.loginDipanggil, 1);
      expect(find.text('Email atau password salah.'), findsOneWidget);
    });

    testWidgets('menampilkan tombol Google dan tautan daftar', (tester) async {
      await _pasang(tester, const LoginPage());
      expect(find.text('Selamat Datang!'), findsOneWidget);
      expect(find.text('Lanjut dengan Google'), findsOneWidget);
      expect(find.text('Lupa password?'), findsOneWidget);
    });
  });

  group('Halaman Daftar', () {
    testWidgets('formulir kosong menampilkan pesan wajib diisi', (tester) async {
      final repo = await _pasang(tester, const RegisterPage());
      await _ketuk(tester, 'Daftar');
      expect(find.text('Nama tidak boleh kosong'), findsOneWidget);
      expect(find.text('Email tidak boleh kosong'), findsOneWidget);
      expect(find.text('Password tidak boleh kosong'), findsOneWidget);
      expect(find.text('Konfirmasi password tidak boleh kosong'), findsOneWidget);
      expect(repo.registerDipanggil, 0);
    });

    testWidgets('email salah format, password pendek, dan konfirmasi berbeda ditolak', (tester) async {
      await _pasang(tester, const RegisterPage());
      await tester.enterText(_kolom(0), 'Uji');
      await tester.enterText(_kolom(1), 'bukan-email');
      await tester.enterText(_kolom(2), 'pendek');
      await tester.enterText(_kolom(3), 'lain');
      await _ketuk(tester, 'Daftar');
      expect(find.text('Format email tidak valid'), findsOneWidget);
      expect(find.text('Password minimal 8 karakter'), findsOneWidget);
      expect(find.text('Password tidak sama'), findsOneWidget);
    });

    testWidgets('data benar tetapi syarat belum dicentang ditolak', (tester) async {
      final repo = await _pasang(tester, const RegisterPage());
      await tester.enterText(_kolom(0), 'Uji');
      await tester.enterText(_kolom(1), 'uji@contoh.com');
      await tester.enterText(_kolom(2), 'rahasia12');
      await tester.enterText(_kolom(3), 'rahasia12');
      await _ketuk(tester, 'Daftar');
      expect(find.text('Kamu harus menyetujui Syarat dan Ketentuan terlebih dahulu.'), findsOneWidget);
      expect(repo.registerDipanggil, 0);
    });

    testWidgets('data benar dan syarat dicentang memanggil pendaftaran', (tester) async {
      final repo = await _pasang(tester, const RegisterPage());
      await tester.enterText(_kolom(0), 'Uji');
      await tester.enterText(_kolom(1), 'uji@contoh.com');
      await tester.enterText(_kolom(2), 'rahasia12');
      await tester.enterText(_kolom(3), 'rahasia12');
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await _ketuk(tester, 'Daftar');
      expect(repo.registerDipanggil, 1);
    });
  });

  group('Halaman Lupa Password', () {
    testWidgets('email kosong dan salah format ditolak', (tester) async {
      final repo = await _pasang(tester, const ForgotPasswordPage());
      await _ketuk(tester, 'Kirim Link Reset');
      expect(find.text('Email tidak boleh kosong'), findsOneWidget);
      await tester.enterText(_kolom(0), 'bukan-email');
      await _ketuk(tester, 'Kirim Link Reset');
      expect(find.text('Format email tidak valid'), findsOneWidget);
      expect(repo.emailReset, isNull);
    });

    testWidgets('email benar mengirim tautan reset dan tombol berubah', (tester) async {
      final repo = await _pasang(tester, const ForgotPasswordPage());
      await tester.enterText(_kolom(0), 'uji@contoh.com');
      await _ketuk(tester, 'Kirim Link Reset');
      expect(repo.emailReset, 'uji@contoh.com');
      expect(find.text('Email Terkirim'), findsOneWidget);
    });
  });

  group('Halaman Pengenalan (onboarding)', () {
    Future<void> pasangOnboarding(WidgetTester tester) async {
      _layarPonsel(tester);
      final router = GoRouter(initialLocation: AppRoutes.onboarding, routes: [
        GoRoute(path: AppRoutes.onboarding, builder: (context, state) => const OnboardingPage()),
        GoRoute(path: AppRoutes.login, builder: (context, state) => const Scaffold(body: Text('HALAMAN MASUK'))),
      ]);
      await tester.pumpWidget(ProviderScope(child: MaterialApp.router(routerConfig: router)));
      await tester.pumpAndSettle();
    }

    testWidgets('Selanjutnya sampai halaman terakhir lalu Mulai Sekarang membuka halaman masuk', (tester) async {
      await pasangOnboarding(tester);
      expect(find.text('Selanjutnya'), findsOneWidget);
      await _ketuk(tester, 'Selanjutnya');
      await _ketuk(tester, 'Selanjutnya');
      expect(find.text('Mulai Sekarang'), findsOneWidget);
      await _ketuk(tester, 'Mulai Sekarang');
      expect(find.text('HALAMAN MASUK'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('onboarding_done'), isTrue);
    });

    testWidgets('Lewati langsung membuka halaman masuk', (tester) async {
      await pasangOnboarding(tester);
      await _ketuk(tester, 'Lewati');
      expect(find.text('HALAMAN MASUK'), findsOneWidget);
    });
  });
}
