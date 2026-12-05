import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bisindo_translator/features/scan/presentation/widgets/scan_action_bar.dart';

void main() {
  Future<Map<String, int>> pump(WidgetTester tester, String text) async {
    final taps = <String, int>{};
    void hit(String key) => taps[key] = (taps[key] ?? 0) + 1;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: ScanActionBar(
            resultText: text,
            onSpacePressed: () => hit('spasi'),
            onBackspacePressed: () => hit('hapus'),
            onResetPressed: () => hit('bersihkan'),
            onSpeakPressed: () => hit('bacakan'),
            onCopyPressed: () => hit('salin'),
          ),
        ),
      ),
    ));
    return taps;
  }

  testWidgets('saat kosong menampilkan petunjuk dan menonaktifkan tombol edit',
      (tester) async {
    final taps = await pump(tester, '');

    expect(find.text('Peragakan huruf di depan kamera'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.tap(find.text('Bersihkan'));
    await tester.tap(find.byTooltip('Salin'));
    await tester.tap(find.text('Spasi'));

    expect(taps, {'spasi': 1});
  });

  testWidgets('saat ada teks semua tombol aktif', (tester) async {
    final taps = await pump(tester, 'HALO');

    expect(find.text('HALO'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.tap(find.text('Bersihkan'));
    await tester.tap(find.byTooltip('Bacakan'));
    await tester.tap(find.byTooltip('Salin'));

    expect(taps, {'hapus': 1, 'bersihkan': 1, 'bacakan': 1, 'salin': 1});
  });

  testWidgets('saran kata tampil dan bisa diketuk', (tester) async {
    String? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: ScanActionBar(
            resultText: 'TER',
            onSpacePressed: () {},
            onBackspacePressed: () {},
            onResetPressed: () {},
            suggestions: const ['TERIMA KASIH'],
            onSuggestionSelected: (word) => picked = word,
          ),
        ),
      ),
    ));

    await tester.tap(find.text('TERIMA KASIH'));
    expect(picked, 'TERIMA KASIH');
  });
}
