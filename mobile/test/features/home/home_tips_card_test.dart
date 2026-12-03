import 'package:bisindo_translator/core/constants/app_strings.dart';
import 'package:bisindo_translator/features/home/presentation/widgets/home_tips_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HomeTipsCard.tipFor', () {
    test('sama sepanjang hari', () {
      expect(
        HomeTipsCard.tipFor(DateTime(2026, 12, 3, 0, 5)),
        HomeTipsCard.tipFor(DateTime(2026, 12, 3, 23, 55)),
      );
    });

    test('berganti keesokan harinya dan selalu dari daftar tips', () {
      final today = HomeTipsCard.tipFor(DateTime(2026, 12, 3));
      final tomorrow = HomeTipsCard.tipFor(DateTime(2026, 12, 4));
      expect(today, isNot(tomorrow));
      expect(AppStrings.homeTips, containsAll([today, tomorrow]));
    });
  });

  testWidgets('panah hanya tampil dan bisa diketuk bila onTap diisi', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              HomeTipsCard(onTap: () => tapped++),
              const HomeTipsCard(key: Key('tanpa-aksi')),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    await tester.tap(find.byType(HomeTipsCard).first);
    expect(tapped, 1);
  });
}
