import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bisindo_translator/core/config/api_config.dart';

void main() {
  group('ApiConfig.normalize', () {
    test('menambah http:// bila belum ada', () {
      expect(ApiConfig.normalize('192.168.1.5:5000'), 'http://192.168.1.5:5000');
    });

    test('membuang garis miring di akhir', () {
      expect(ApiConfig.normalize('http://192.168.1.5:5000/'), 'http://192.168.1.5:5000');
    });

    test('membuang akhiran /api', () {
      expect(ApiConfig.normalize('http://192.168.1.5:5000/api'), 'http://192.168.1.5:5000');
    });

    test('mempertahankan https', () {
      expect(ApiConfig.normalize('https://bisindo.example.com'), 'https://bisindo.example.com');
    });

    test('nilai kosong kembali ke server produksi', () {
      expect(ApiConfig.normalize('   '), ApiConfig.productionBaseUrl);
    });
  });

  group('alamat bawaan', () {
    test('langsung memakai server online, tanpa perlu diatur pengguna', () {
      expect(ApiConfig.baseUrl, 'https://bisindo-translator.up.railway.app');
      expect(ApiConfig.baseUrl.startsWith('https://'), isTrue);
    });
  });

  group('ApiConfig.clearLegacyOverride', () {
    test('menghapus alamat manual dari versi lama', () async {
      SharedPreferences.setMockInitialValues({
        'api_base_url': 'http://192.168.1.5:5000',
        'lain': 'tetap',
      });

      await ApiConfig.clearLegacyOverride();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('api_base_url'), isFalse);
      expect(prefs.getString('lain'), 'tetap');
      expect(ApiConfig.baseUrl, ApiConfig.productionBaseUrl);
    });
  });
}
