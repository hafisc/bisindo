import 'package:shared_preferences/shared_preferences.dart';

/// Alamat server BISINDO (prediksi, kamus, riwayat, dan profil).
///
/// Aplikasi selalu memakai server online, sehingga pengguna tidak perlu
/// mengisi alamat apa pun. Untuk pengembangan dengan server di laptop, alamat
/// bisa diganti saat build lewat `--dart-define`:
///
/// ```bash
/// adb reverse tcp:5000 tcp:5000
/// flutter run --dart-define=API_BASE_URL=http://127.0.0.1:5000
/// ```
class ApiConfig {
  const ApiConfig._();

  /// Server produksi yang di-hosting di Railway.
  static const String productionBaseUrl =
      'https://bisindo-translator.up.railway.app';

  static const String _buildTimeBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: productionBaseUrl,
  );

  /// Alamat yang dipakai seluruh aplikasi.
  static final String baseUrl = normalize(_buildTimeBaseUrl);

  /// Kunci alamat manual dari versi lama, saat alamat masih bisa diisi di
  /// layar Scan. Dihapus supaya perangkat lama tidak tertahan di alamat
  /// laptop yang sudah tidak aktif.
  static const String _legacyPrefsKey = 'api_base_url';

  /// Bersihkan alamat manual peninggalan versi lama. Panggil sekali saat
  /// aplikasi mulai.
  static Future<void> clearLegacyOverride() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(_legacyPrefsKey)) {
        await prefs.remove(_legacyPrefsKey);
      }
    } catch (_) {
      // Gagal membaca penyimpanan tidak memengaruhi alamat yang dipakai.
    }
  }

  /// Rapikan alamat menjadi URL yang bisa dipakai client.
  ///
  /// Awalan `http://` ditambahkan bila belum ada skema, garis miring di akhir
  /// dibuang, dan akhiran `/api` dihapus karena client menambahkannya sendiri.
  static String normalize(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return productionBaseUrl;

    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'http://$value';
    }

    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }

    if (value.endsWith('/api')) {
      value = value.substring(0, value.length - '/api'.length);
    }

    return value;
  }
}
