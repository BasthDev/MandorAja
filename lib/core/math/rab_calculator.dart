/// Exact integer milli-unit RAB calculator matching SQL:
/// ROUND((qty_milli * unit_price_idr) / 1000)
class RabItemInput {
  const RabItemInput({
    required this.name,
    required this.qty,
    required this.unit,
    required this.unitPriceIdr,
  });

  final String name;
  final double qty;
  final String unit;
  final int unitPriceIdr;

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'qty': qty,
        'unit': unit.trim(),
        'unit_price_idr': unitPriceIdr,
      };
}

class RabCalculator {
  RabCalculator._();

  static final _halfBig = BigInt.from(500);
  static final _thousandBig = BigInt.from(1000);

  static int calculateItemSubtotalIdr(double qty, int unitPriceIdr) {
    final qtyMilli = (qty * 1000).round();
    // Fast path: guaranteed no 64-bit int overflow when both factors <= 10^9
    if (qtyMilli.abs() <= 1000000000 && unitPriceIdr.abs() <= 1000000000) {
      final raw = qtyMilli * unitPriceIdr;
      return raw.isNegative ? (raw - 500) ~/ 1000 : (raw + 500) ~/ 1000;
    }
    // Overflow-safe BigInt fallback for massive construction budgets (Rp 100M+)
    final rawBig = BigInt.from(qtyMilli) * BigInt.from(unitPriceIdr);
    final rounded = rawBig.isNegative
        ? (rawBig - _halfBig) ~/ _thousandBig
        : (rawBig + _halfBig) ~/ _thousandBig;
    return rounded.toInt();
  }

  static int calculateRabTotalIdr(List<RabItemInput> items) {
    return items.fold<int>(
      0,
      (acc, item) => acc + calculateItemSubtotalIdr(item.qty, item.unitPriceIdr),
    );
  }
}
