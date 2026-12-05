/// Parsed representation of an ingredient measurement string.
class ParsedMeasure {
  const ParsedMeasure({
    required this.quantity,
    required this.unit,
    required this.isNumeric,
  });

  final double quantity;
  final String unit;
  final bool isNumeric;
}

/// Parses and formats ingredient quantities and units so matching `(nama_bahan, satuan)`
/// entries can be summed and subtracted accurately across meals.
class MeasureParser {
  MeasureParser._();

  static final RegExp _mixedFraction = RegExp(
    r'^\s*(\d+)\s+(\d+)\s*/\s*(\d+)(?:\s*(.*))?$',
  );
  static final RegExp _fraction = RegExp(r'^\s*(\d+)\s*/\s*(\d+)(?:\s*(.*))?$');
  static final RegExp _decimalOrInt = RegExp(
    r'^\s*(\d+(?:[.,]\d+)?)(?:\s*(.*))?$',
  );

  static ParsedMeasure parse(String rawMeasure) {
    final trimmed = rawMeasure.trim();
    if (trimmed.isEmpty) {
      return const ParsedMeasure(quantity: 1, unit: '', isNumeric: false);
    }

    final mixedMatch = _mixedFraction.firstMatch(trimmed);
    if (mixedMatch != null) {
      final whole = double.parse(mixedMatch.group(1)!);
      final num = double.parse(mixedMatch.group(2)!);
      final den = double.parse(mixedMatch.group(3)!);
      final unit = _normalizeUnit(mixedMatch.group(4) ?? '');
      if (den > 0) {
        return ParsedMeasure(
          quantity: whole + (num / den),
          unit: unit,
          isNumeric: true,
        );
      }
    }

    final fracMatch = _fraction.firstMatch(trimmed);
    if (fracMatch != null) {
      final num = double.parse(fracMatch.group(1)!);
      final den = double.parse(fracMatch.group(2)!);
      final unit = _normalizeUnit(fracMatch.group(3) ?? '');
      if (den > 0) {
        return ParsedMeasure(
          quantity: num / den,
          unit: unit,
          isNumeric: true,
        );
      }
    }

    final numMatch = _decimalOrInt.firstMatch(trimmed);
    if (numMatch != null) {
      final value = double.parse(numMatch.group(1)!.replaceAll(',', '.'));
      final unit = _normalizeUnit(numMatch.group(2) ?? '');
      return ParsedMeasure(quantity: value, unit: unit, isNumeric: true);
    }

    return ParsedMeasure(
      quantity: 1,
      unit: trimmed.toLowerCase(),
      isNumeric: false,
    );
  }

  static String _normalizeUnit(String rawUnit) =>
      rawUnit.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String formatNumber(double value) {
    final rounded = (value * 100).round() / 100;
    if ((rounded - rounded.roundToDouble()).abs() < 0.001) {
      return rounded.round().toString();
    }
    return rounded.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  static String formatTotal({
    required double quantity,
    required String unit,
    required bool isNumeric,
  }) {
    if (!isNumeric) {
      if (unit.isEmpty) return '';
      return quantity > 1.001 ? '$unit (${formatNumber(quantity)}x)' : unit;
    }
    final qtyText = formatNumber(quantity);
    return unit.isEmpty ? qtyText : '$qtyText $unit';
  }
}
