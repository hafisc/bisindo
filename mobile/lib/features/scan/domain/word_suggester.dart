/// Saran kata dan ungkapan dari huruf yang sedang dieja.
///
/// Model hanya mengenali huruf, jadi pengguna mengeja kata huruf demi huruf.
/// Saran ini mempercepatnya: setelah T-E-R terbaca, pengguna cukup mengetuk
/// "TERIMA KASIH". Ungkapan beberapa kata dicocokkan tanpa spasi, karena
/// huruf dieja tanpa jeda di antara kata.
class WordSuggester {
  const WordSuggester({this.vocabulary = defaultVocabulary, this.limit = 3});

  /// Daftar kata, urut dari yang paling sering dipakai. Urutan ini menjadi
  /// urutan saran bila beberapa kata sama-sama cocok.
  final List<String> vocabulary;

  /// Jumlah saran paling banyak.
  final int limit;

  /// Kata dan ungkapan sehari-hari dalam percakapan dengan teman tuli.
  static const List<String> defaultVocabulary = [
    'TERIMA KASIH',
    'SAMA-SAMA',
    'MAAF',
    'TOLONG',
    'HALO',
    'APA KABAR',
    'SELAMAT PAGI',
    'SELAMAT SIANG',
    'SELAMAT SORE',
    'SELAMAT MALAM',
    'SAMPAI JUMPA',
    'YA',
    'TIDAK',
    'BAIK',
    'SAYA',
    'KAMU',
    'KITA',
    'NAMA',
    'SIAPA',
    'APA',
    'DI MANA',
    'KAPAN',
    'BERAPA',
    'BAGAIMANA',
    'KENAPA',
    'MAU',
    'BISA',
    'BOLEH',
    'SUDAH',
    'BELUM',
    'SEKARANG',
    'NANTI',
    'BESOK',
    'KEMARIN',
    'HARI INI',
    'MAKAN',
    'MINUM',
    'TIDUR',
    'PULANG',
    'PERGI',
    'DATANG',
    'TUNGGU',
    'BANTU',
    'MENGERTI',
    'BELAJAR',
    'SEKOLAH',
    'KAMPUS',
    'RUMAH',
    'TEMAN',
    'KELUARGA',
    'IBU',
    'AYAH',
    'KAKAK',
    'ADIK',
    'SAKIT',
    'SENANG',
    'SEDIH',
    'LAPAR',
    'HAUS',
    'TOILET',
    'DOKTER',
    'UANG',
    'AIR',
    'TULI',
    'DENGAR',
    'ISYARAT',
    'BAHASA ISYARAT',
    'SELAMAT',
    'HATI-HATI',
    'PERMISI',
  ];

  /// Saran untuk kata terakhir di [text], atau daftar kosong bila belum ada
  /// huruf yang dieja.
  ///
  /// Kata yang sudah persis sama dengan saran tidak disarankan lagi.
  List<String> suggest(String text) {
    final partial = currentPartial(text).toUpperCase();
    if (partial.isEmpty) return const [];

    final results = <String>[];
    for (final word in vocabulary) {
      final key = _letters(word);
      if (key.length > partial.length && key.startsWith(partial)) {
        results.add(word);
        if (results.length == limit) break;
      }
    }
    return results;
  }

  /// Ganti kata yang sedang dieja di [text] dengan [word], lalu beri spasi
  /// supaya huruf berikutnya menjadi kata baru.
  String apply(String text, String word) {
    final partial = currentPartial(text);
    final prefix = text.substring(0, text.length - partial.length);
    return '$prefix$word ';
  }

  /// Huruf yang dieja sejak spasi terakhir. Kosong bila teks diakhiri spasi.
  static String currentPartial(String text) {
    final lastSpace = text.lastIndexOf(' ');
    final partial = text.substring(lastSpace + 1);
    return _letters(partial) == partial.toUpperCase() ? partial : '';
  }

  static String _letters(String value) =>
      value.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
}
