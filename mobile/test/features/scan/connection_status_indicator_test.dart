import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bisindo_translator/features/scan/data/models/prediction_status.dart';
import 'package:bisindo_translator/features/scan/presentation/widgets/connection_status_indicator.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('tidak menampilkan apa pun saat sudah terhubung', (tester) async {
    await tester.pumpWidget(_wrap(
      const ConnectionStatusIndicator(status: PredictionStatus.ready),
    ));

    expect(find.byType(Text), findsNothing);
    expect(find.byIcon(Icons.wifi_off_rounded), findsNothing);
  });

  testWidgets('menampilkan penanda kecil saat menghubungkan', (tester) async {
    await tester.pumpWidget(_wrap(
      const ConnectionStatusIndicator(status: PredictionStatus.connecting),
    ));

    expect(find.text('Menyiapkan penerjemah...'), findsOneWidget);
  });

  testWidgets('saat gagal menampilkan pesan ringkas dan tombol coba lagi', (tester) async {
    var retried = 0;
    await tester.pumpWidget(_wrap(
      ConnectionStatusIndicator(
        status: PredictionStatus.error,
        errorMessage: 'Tidak ada koneksi internet.',
        onRetry: () => retried++,
      ),
    ));

    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
    expect(find.textContaining('http'), findsNothing);

    await tester.tap(find.text('Coba lagi'));
    expect(retried, 1);
  });
}
