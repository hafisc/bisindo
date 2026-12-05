import 'package:flutter_test/flutter_test.dart';

import 'package:bisindo_translator/features/scan/domain/word_suggester.dart';

void main() {
  const suggester = WordSuggester();

  group('suggest', () {
    test('menyarankan ungkapan dari huruf awal yang dieja', () {
      expect(suggester.suggest('TER'), ['TERIMA KASIH']);
    });

    test('ungkapan beberapa kata dicocokkan tanpa spasi', () {
      expect(suggester.suggest('TERIMAKA'), ['TERIMA KASIH']);
      expect(suggester.suggest('SELAMATP'), ['SELAMAT PAGI']);
    });

    test('hanya kata terakhir yang dipakai', () {
      expect(suggester.suggest('SAYA MA'), contains('MAAF'));
    });

    test('paling banyak tiga saran, urut dari yang paling sering', () {
      final result = suggester.suggest('S');
      expect(result.length, 3);
      expect(result.first, 'SAMA-SAMA');
    });

    test('kosong bila belum ada huruf atau kata sudah selesai', () {
      expect(suggester.suggest(''), isEmpty);
      expect(suggester.suggest('MAAF '), isEmpty);
      expect(suggester.suggest('MAAF'), isEmpty);
    });

    test('kosong bila tidak ada kata yang cocok', () {
      expect(suggester.suggest('XQ'), isEmpty);
    });
  });

  group('apply', () {
    test('mengganti kata yang dieja dan menambah spasi', () {
      expect(suggester.apply('TERI', 'TERIMA KASIH'), 'TERIMA KASIH ');
    });

    test('kata sebelumnya tidak berubah', () {
      expect(suggester.apply('HALO TE', 'TEMAN'), 'HALO TEMAN ');
    });
  });
}
