import 'package:flutter_test/flutter_test.dart';
import 'package:mandoraja/core/math/rab_calculator.dart';
import 'package:mandoraja/core/utils/phone_formatter.dart';

void main() {
  group('RabCalculator Edge Cases', () {
    test('computes milli-unit precision accurately', () {
      final total = RabCalculator.calculateRabTotalIdr([
        const RabItemInput(name: 'Semen', qty: 2.5, unit: 'sak', unitPriceIdr: 75000),
        const RabItemInput(name: 'Pasir', qty: 1.0, unit: 'truk', unitPriceIdr: 500000),
      ]);
      expect(total, 687500);
    });

    test('handles zero, negative, and extreme decimal rounding', () {
      expect(RabCalculator.calculateItemSubtotalIdr(0, 50000), 0);
      expect(RabCalculator.calculateItemSubtotalIdr(-2.0, 50000), -100000);
      expect(RabCalculator.calculateItemSubtotalIdr(0.001, 1000), 1);
      expect(RabCalculator.calculateItemSubtotalIdr(1.999, 1000), 1999);
    });

    test('overflow guard: handles massive Rp 100M+ construction budgets safely', () {
      // 50,000 m3 * Rp 2,500,000 = Rp 125,000,000,000 (125 Miliar)
      expect(
        RabCalculator.calculateItemSubtotalIdr(50000.0, 2500000),
        125000000000,
      );
      // 5,000,000 * Rp 2,500,000 = Rp 12.5 Triliun (would overflow 64-bit int without BigInt fallback)
      expect(
        RabCalculator.calculateItemSubtotalIdr(5000000.0, 2500000),
        12500000000000,
      );
    });
  });

  group('normalizeIndonesianPhone Edge Cases', () {
    test('normalizes 08xx, +62, spaces, dashes, and WhatsApp invisible chars', () {
      expect(normalizeIndonesianPhone('081234567890'), '6281234567890');
      expect(normalizeIndonesianPhone('0812-3456-7890'), '6281234567890');
      expect(normalizeIndonesianPhone('+62 812 3456 7890'), '6281234567890');
      expect(normalizeIndonesianPhone('81234567890'), '6281234567890');
      expect(normalizeIndonesianPhone('\u200E0812\u00A03456\u200E7890'), '6281234567890');
    });

    test('rejects empty, non-digits, too short, and non-Indonesia prefixes', () {
      expect(normalizeIndonesianPhone(''), isNull);
      expect(normalizeIndonesianPhone('   '), isNull);
      expect(normalizeIndonesianPhone('abc-def'), isNull);
      expect(normalizeIndonesianPhone('12345'), isNull);
      expect(normalizeIndonesianPhone('+14155552671'), isNull);
    });
  });
}
