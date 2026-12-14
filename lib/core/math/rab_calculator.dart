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

  static int calculateItemSubtotalIdr(double qty, int unitPriceIdr) {
    final qtyMilli = BigInt.from((qty * 1000).round());
    final price = BigInt.from(unitPriceIdr);
    final raw = qtyMilli * price;
    final rounded = (raw + BigInt.from(500)) ~/ BigInt.from(1000);
    return rounded.toInt();
  }

  static int calculateRabTotalIdr(List<RabItemInput> items) {
    return items.fold<int>(
      0,
      (acc, item) => acc + calculateItemSubtotalIdr(item.qty, item.unitPriceIdr),
    );
  }
}
