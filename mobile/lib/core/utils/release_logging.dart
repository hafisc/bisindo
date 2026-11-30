import 'package:flutter/foundation.dart';

/// Mematikan [debugPrint] di build release.
///
/// `debugPrint` tetap menulis ke logcat walaupun APK dibangun dengan mode
/// release, dan log itu bisa dibaca siapa saja lewat `adb logcat`. Di aplikasi
/// ini log berisi email dan UID pengguna (OWASP Mobile M6: Inadequate Privacy
/// Controls), jadi di release semua `debugPrint` dibuang. Mode debug dan
/// profile tidak berubah, sehingga log tetap ada saat pengembangan.
void silenceDebugPrintInRelease({bool isRelease = kReleaseMode}) {
  if (!isRelease) return;
  debugPrint = (String? message, {int? wrapWidth}) {};
}
