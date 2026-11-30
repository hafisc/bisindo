import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bisindo_translator/core/utils/release_logging.dart';

/// OWASP Mobile M6: log berisi data pribadi tidak boleh keluar di release.
void main() {
  late DebugPrintCallback original;
  late List<String?> printed;

  setUp(() {
    original = debugPrint;
    printed = [];
    debugPrint = (String? message, {int? wrapWidth}) => printed.add(message);
  });

  tearDown(() => debugPrint = original);

  test('release: debugPrint tidak mencetak apa pun', () {
    silenceDebugPrintInRelease(isRelease: true);

    debugPrint('[AUTH DATA] Login success: budi@mail.com');

    expect(printed, isEmpty);
  });

  test('debug: debugPrint tetap mencetak untuk pengembangan', () {
    silenceDebugPrintInRelease(isRelease: false);

    debugPrint('pesan debug');

    expect(printed, ['pesan debug']);
  });
}
