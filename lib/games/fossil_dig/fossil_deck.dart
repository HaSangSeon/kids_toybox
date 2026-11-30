import 'dart:math';

/// Each shuffled batch contains every dinosaur once; batch boundaries never
/// repeat the previous dinosaur. A new game gets a fresh random first dinosaur.
class FossilDeck {
  FossilDeck(this.count, {Random? random}) : _random = random ?? Random() {
    if (count < 2) {
      throw ArgumentError.value(count, 'count', 'Must be at least 2');
    }
  }

  final int count;
  final Random _random;
  final List<int> _remaining = [];
  int? _previous;

  int draw() {
    if (_remaining.isEmpty) {
      _remaining.addAll(List.generate(count, (i) => i)..shuffle(_random));
      if (_remaining.last == _previous) {
        final index = _random.nextInt(count - 1);
        final swap = _remaining[index];
        _remaining[index] = _remaining.last;
        _remaining[_remaining.length - 1] = swap;
      }
    }
    return _previous = _remaining.removeLast();
  }
}
