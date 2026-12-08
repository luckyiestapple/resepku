import 'recipe_model.dart';

/// Represents a scheduled meal slot in the `meal_plans` SQLite table.
class MealPlanModel {
  const MealPlanModel({
    this.id,
    required this.planDate,
    required this.mealType,
    required this.mealId,
    required this.recipe,
  });

  final int? id;
  final String planDate;
  final String mealType;
  final String mealId;
  final RecipeModel recipe;

  factory MealPlanModel.fromJoinedRow(Map<String, dynamic> row) {
    return MealPlanModel(
      id: row['plan_id'] as int?,
      planDate: (row['plan_date'] ?? '').toString(),
      mealType: (row['plan_meal_type'] ?? row['meal_type'] ?? '').toString(),
      mealId: (row['meal_id'] ?? '').toString(),
      recipe: RecipeModel.fromMap(row),
    );
  }
}
