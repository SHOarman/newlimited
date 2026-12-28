import 'package:flutter_test/flutter_test.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';

void main() {
  group('formatCompactCount', () {
    test('formats values below 1000 as exact integers', () {
      expect(formatCompactCount(-5), '0');
      expect(formatCompactCount(0), '0');
      expect(formatCompactCount(19), '19');
      expect(formatCompactCount(999), '999');
    });

    test('formats thousands with k suffix cleanly', () {
      expect(formatCompactCount(1000), '1k');
      expect(formatCompactCount(1049), '1k');
      expect(formatCompactCount(1200), '1.2k');
      expect(formatCompactCount(10000), '10k');
      expect(formatCompactCount(10500), '10.5k');
      expect(formatCompactCount(99990), '100k');
      expect(formatCompactCount(250400), '250k');
      expect(formatCompactCount(999500), '1M');
    });

    test('formats millions and billions cleanly', () {
      expect(formatCompactCount(1000000), '1M');
      expect(formatCompactCount(1500000), '1.5M');
      expect(formatCompactCount(10000000), '10M');
      expect(formatCompactCount(999500000), '1B');
      expect(formatCompactCount(1200000000), '1.2B');
    });
  });
}
