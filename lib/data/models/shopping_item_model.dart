/// Represents an entry in the `shopping_list` SQLite table.
class ShoppingItemModel {
  const ShoppingItemModel({
    required this.id,
    required this.ingredient,
    required this.measure,
    required this.recipeName,
    this.mealId,
    this.mealPlanId,
    required this.isChecked,
    this.createdAt = '',
  });

  final int id;
  final String ingredient;
  final String measure;
  final String recipeName;
  final String? mealId;
  final int? mealPlanId;
  final bool isChecked;
  final String createdAt;

  factory ShoppingItemModel.fromMap(Map<String, dynamic> row) {
    return ShoppingItemModel(
      id: row['id'] as int,
      ingredient: (row['ingredient'] ?? '').toString(),
      measure: (row['measure'] ?? '').toString(),
      recipeName: (row['recipe_name'] ?? '').toString(),
      mealId: row['meal_id']?.toString(),
      mealPlanId: row['meal_plan_id'] as int?,
      isChecked: row['is_checked'] == 1,
      createdAt: (row['created_at'] ?? '').toString(),
    );
  }
}
