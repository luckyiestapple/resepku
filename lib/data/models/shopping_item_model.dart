import '../../../core/utils/measure_parser.dart';

/// Represents an accumulated ingredient row in the SQLite `shopping_list` table.
class ShoppingItemModel {
  const ShoppingItemModel({
    required this.id,
    required this.namaBahan,
    required this.normalizedName,
    required this.jumlah,
    required this.satuan,
    required this.isNumeric,
    required this.usedInRecipes,
    required this.isChecked,
    this.createdAt = '',
  });

  final int id;
  final String namaBahan;
  final String normalizedName;
  final double jumlah;
  final String satuan;
  final bool isNumeric;
  final String usedInRecipes;
  final bool isChecked;
  final String createdAt;

  String get formattedMeasure => MeasureParser.formatTotal(
    quantity: jumlah,
    unit: satuan,
    isNumeric: isNumeric,
  );

  String get displayTitle => formattedMeasure.isEmpty
      ? namaBahan
      : '$namaBahan  •  $formattedMeasure';

  factory ShoppingItemModel.fromMap(Map<String, dynamic> row) {
    return ShoppingItemModel(
      id: row['id'] as int,
      namaBahan: (row['nama_bahan'] ?? row['ingredient'] ?? '').toString(),
      normalizedName:
          (row['normalized_name'] ??
                  (row['nama_bahan'] ?? row['ingredient'] ?? '')
                      .toString()
                      .trim()
                      .toLowerCase())
              .toString(),
      jumlah: ((row['jumlah'] ?? 1) as num).toDouble(),
      satuan: (row['satuan'] ?? row['measure'] ?? '').toString(),
      isNumeric: (row['is_numeric'] ?? 1) == 1,
      usedInRecipes: (row['used_in_recipes'] ?? row['recipe_name'] ?? '')
          .toString(),
      isChecked: row['is_checked'] == 1,
      createdAt: (row['created_at'] ?? '').toString(),
    );
  }
}
