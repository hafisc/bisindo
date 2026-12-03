import '../../domain/models/dictionary_item.dart';

/// Isi Kamus: huruf A–Z BISINDO. Gambar dari `assets/images/alphabet/`,
/// panduan dari `assets/data/bisindo_poses.json`.
class DummyDictionaryRepository {
  static final List<DictionaryItem> allItems = [
    // Alphabet A-Z
    ...List.generate(26, (index) {
      final letter = String.fromCharCode('A'.codeUnitAt(0) + index);
      return DictionaryItem(
        id: 'letter_$letter',
        title: letter,
        category: DictionaryCategory.huruf,
        imageUrl: '',
        // Ilustrasi, cara melakukan, dan tips huruf diambil dari
        // assets/data/bisindo_poses.json lewat LetterPoseRepository.
      );
    }),

    // Kata belum dimasukkan: model deteksi baru mengenali huruf, dan
    // panduan kata perlu dicek dulu dengan sumber BISINDO yang tepercaya.
  ];

  static List<DictionaryItem> getItemsByCategory(DictionaryCategory? category) {
    if (category == null) return allItems;
    return allItems.where((item) => item.category == category).toList();
  }

  static DictionaryItem? getItemById(String id) {
    try {
      return allItems.firstWhere((item) => item.id == id);
    } catch (e) {
      return null;
    }
  }

  static List<DictionaryItem> searchItems(String query) {
    if (query.isEmpty) return allItems;
    final lowerQuery = query.toLowerCase();
    return allItems
        .where((item) => item.title.toLowerCase().contains(lowerQuery))
        .toList();
  }
}
