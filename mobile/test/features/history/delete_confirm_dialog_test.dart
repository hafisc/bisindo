import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bisindo_translator/features/history/presentation/widgets/delete_confirm_dialog.dart';

void main() {
  late bool? hasil;
  late int konfirmasi;

  Future<void> bukaDialog(WidgetTester tester) async {
    hasil = null;
    konfirmasi = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              hasil = await DeleteConfirmDialog.show(
                context: context,
                title: 'Hapus Item Riwayat',
                message: 'Yakin ingin menghapus?',
                onConfirm: () => konfirmasi++,
              );
            },
            child: const Text('buka'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
  }

  testWidgets('dialog menampilkan judul, pesan, Batal, dan Hapus', (tester) async {
    await bukaDialog(tester);
    expect(find.text('Hapus Item Riwayat'), findsOneWidget);
    expect(find.text('Yakin ingin menghapus?'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
  });

  testWidgets('Batal menutup dialog tanpa menghapus', (tester) async {
    await bukaDialog(tester);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(hasil, isFalse);
    expect(konfirmasi, 0);
    expect(find.text('Hapus Item Riwayat'), findsNothing);
  });

  testWidgets('Hapus menutup dialog dan menjalankan penghapusan', (tester) async {
    await bukaDialog(tester);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(hasil, isTrue);
    expect(konfirmasi, 1);
  });
}
