import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/config/auth_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/user_model.dart';
import 'auth_remote_data_source.dart';

/// Implementation of [AuthRemoteDataSource] using Firebase Auth and Google Sign-In SDK.
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  AuthRemoteDataSourceImpl({
    FirebaseAuth? auth,
    GoogleSignIn? googleSignIn,
    String? serverClientId,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: ['email', 'profile'],
              serverClientId:
                  AuthConfig.resolveServerClientId(serverClientId) ??
                      AuthConfig.googleServerClientId,
            );

  @override
  Stream<UserModel?> get authStateChanges => _auth.authStateChanges().map(
        (user) => user == null ? null : UserModel.fromFirebaseUser(user),
      );

  @override
  UserModel? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : UserModel.fromFirebaseUser(user);
  }

  @override
  Future<UserModel> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;
    await user.updateDisplayName(name.trim());
    await user.sendEmailVerification();

    debugPrint('[AUTH DATA] Registered: ${user.email} — verification email sent.');
    return UserModel.fromFirebaseUser(user);
  }

  @override
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;
    await user.reload();
    final refreshedUser = _auth.currentUser!;

    if (!refreshedUser.emailVerified) {
      await _auth.signOut();
      throw EmailNotVerifiedException(email: email.trim());
    }

    debugPrint('[AUTH DATA] Login success: ${refreshedUser.email}');
    return UserModel.fromFirebaseUser(refreshedUser);
  }

  @override
  Future<UserModel> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      throw const GoogleSignInCancelledException();
    }

    final googleAuth = await googleUser.authentication;
    debugPrint(
      '[AUTH DATA] Google token received - idToken: ${googleAuth.idToken != null ? "ada" : "NULL"}, '
      'accessToken: ${googleAuth.accessToken != null ? "ada" : "NULL"}',
    );
    if (googleAuth.idToken == null && googleAuth.accessToken == null) {
      throw const AppException(
        'Gagal memperoleh token autentikasi Google. Pastikan SHA-1/SHA-256 telah terdaftar di Firebase Console.',
      );
    }
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user!;

    debugPrint('[AUTH DATA] Google sign-in success: ${user.email}');
    return UserModel.fromFirebaseUser(user);
  }

  /// Akun yang sedang login bila emailnya sama, supaya halaman verifikasi
  /// tidak perlu login ulang setiap kali memeriksa status. Bila belum ada,
  /// login dengan email dan password. [signedInHere] bernilai true bila sesi
  /// dibuat oleh pemanggilan ini.
  Future<({User user, bool signedInHere})> _sessionFor(
    String email,
    String password,
  ) async {
    final current = _auth.currentUser;
    final target = email.trim().toLowerCase();
    if (current != null && (current.email ?? '').toLowerCase() == target) {
      return (user: current, signedInHere: false);
    }
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return (user: credential.user!, signedInHere: true);
  }

  @override
  Future<void> sendVerificationEmail({
    required String email,
    required String password,
  }) async {
    final session = await _sessionFor(email, password);
    await session.user.reload();

    if (!_auth.currentUser!.emailVerified) {
      await _auth.currentUser!.sendEmailVerification();
      debugPrint('[AUTH DATA] Verification email resent to $email');
    }
  }

  @override
  Future<bool> checkEmailVerified({
    required String email,
    required String password,
  }) async {
    try {
      final session = await _sessionFor(email, password);
      await session.user.reload();
      // Sesi dibiarkan aktif walau belum terverifikasi: halaman verifikasi
      // memeriksa ulang berkala, dan begitu terverifikasi pengguna langsung
      // masuk tanpa mengetik password lagi.
      return _auth.currentUser?.emailVerified ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
    debugPrint('[AUTH DATA] Password reset email sent to $email');
  }

  /// True bila akun memakai provider email/password (bukan hanya Google).
  bool _hasPasswordProvider(User user) {
    return user.providerData.any((info) => info.providerId == 'password');
  }

  User _requireCurrentUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AppException('Sesi tidak ditemukan. Silakan masuk ulang.');
    }
    return user;
  }

  @override
  Future<void> reauthenticate({required String password}) async {
    final user = _requireCurrentUser();

    if (!_hasPasswordProvider(user)) {
      throw const PasswordNotSetException();
    }

    final email = user.email;
    if (email == null || email.isEmpty) {
      throw const AppException('Email akun tidak ditemukan.');
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );

    await user.reauthenticateWithCredential(credential);
    debugPrint('[AUTH DATA] Reauthenticated: $email');
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await reauthenticate(password: currentPassword);

    final user = _requireCurrentUser();
    await user.updatePassword(newPassword);

    debugPrint('[AUTH DATA] Password diperbarui untuk ${user.email}');
  }

  /// Reautentikasi memakai akun Google, dipakai saat membuat password bila
  /// Firebase meminta login ulang.
  Future<void> _reauthenticateWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      throw const GoogleSignInCancelledException();
    }

    final googleAuth = await googleUser.authentication;
    debugPrint(
      '[AUTH DATA] Google token received - idToken: ${googleAuth.idToken != null ? "ada" : "NULL"}, '
      'accessToken: ${googleAuth.accessToken != null ? "ada" : "NULL"}',
    );
    if (googleAuth.idToken == null && googleAuth.accessToken == null) {
      throw const AppException(
        'Gagal memperoleh token autentikasi Google. Pastikan SHA-1/SHA-256 telah terdaftar di Firebase Console.',
      );
    }
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    await _requireCurrentUser().reauthenticateWithCredential(credential);
    debugPrint('[AUTH DATA] Reauthenticated via Google.');
  }

  @override
  Future<void> setPassword({required String newPassword}) async {
    final user = _requireCurrentUser();
    final email = user.email;
    if (email == null || email.isEmpty) {
      throw const AppException('Email akun tidak ditemukan.');
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: newPassword,
    );

    try {
      await user.linkWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      // Firebase meminta login ulang bila sesi sudah lama. Verifikasi lewat
      // Google lalu coba sekali lagi.
      if (e.code != 'requires-recent-login') rethrow;
      await _reauthenticateWithGoogle();
      await _requireCurrentUser().linkWithCredential(credential);
    }

    await _requireCurrentUser().reload();
    debugPrint('[AUTH DATA] Password dibuat untuk $email');
  }

  @override
  Future<void> logout() async {
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
    debugPrint('[AUTH DATA] Logged out.');
  }
}