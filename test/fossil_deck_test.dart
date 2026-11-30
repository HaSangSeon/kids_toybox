import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_toybox/games/fossil_dig/fossil_deck.dart';

void main() {
  test(
    'Every shuffled batch contains all species, with no boundary repeat',
    () {
      for (var seed = 0; seed < 50; seed++) {
        final deck = FossilDeck(12, random: Random(seed));
        int? previous;
        for (var batch = 0; batch < 10; batch++) {
          final seen = <int>{};
          for (var i = 0; i < 12; i++) {
            final next = deck.draw();
            expect(next, isNot(previous));
            expect(seen.add(next), isTrue);
            previous = next;
          }
          expect(seen, unorderedEquals(List.generate(12, (i) => i)));
        }
      }
    },
  );

  test('Fresh games do not always start at the same species', () {
    final starts = {
      for (var seed = 0; seed < 40; seed++)
        FossilDeck(12, random: Random(seed)).draw(),
    };
    expect(starts.length, greaterThan(1));
  });
}
