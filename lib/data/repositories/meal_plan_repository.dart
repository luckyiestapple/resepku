import 'package:sqflite/sqflite.dart';

import '../../core/utils/recipe_labels.dart';
import '../datasources/local/app_database.dart';
import '../models/meal_plan_model.dart';
import '../models/recipe_model.dart';
import 'recipe_repository.dart';

/// Repository managing weekly/daily `meal_plans` and `planner_notes` in SQLite.
class MealPlanRepository {
  MealPlanRepository({
    AppDatabase? database,
    RecipeRepository? recipeRepository,
  }) : _db = database ?? AppDatabase.instance,
       _recipeRepo = recipeRepository ?? RecipeRepository(database: database);

  final AppDatabase _db;
  final RecipeRepository _recipeRepo;

  Future<void> saveMealPlan(
    DateTime date,
    String mealType,
    RecipeModel recipe,
  ) async {
    final resolved =
        recipe.ingredients.isEmpty && !recipe.isLocal
        ? await _safeFetchDetails(recipe)
        : recipe;

    await _recipeRepo.upsertRecipe(resolved);
    final db = await _db.database;
    await db.insert('meal_plans', {
      'plan_date': dateKey(date),
      'meal_type': mealType,
      'meal_id': resolved.id,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _db.plannerVersion.value++;
  }

  Future<RecipeModel> _safeFetchDetails(RecipeModel fallback) async {
    try {
      return await _recipeRepo.getRecipeDetails(fallback.id);
    } catch (_) {
      return fallback;
    }
  }

  Future<Map<String, List<MealPlanModel>>> getMealPlansInRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        mp.id AS plan_id,
        mp.plan_date,
        mp.meal_type,
        r.*
      FROM meal_plans mp
      INNER JOIN recipes r ON r.meal_id = mp.meal_id
      WHERE mp.plan_date >= ? AND mp.plan_date <= ?
      ORDER BY mp.plan_date ASC, mp.meal_type ASC
      ''',
      [dateKey(start), dateKey(end)],
    );

    final grouped = <String, List<MealPlanModel>>{};
    for (final row in rows) {
      final entry = MealPlanModel.fromJoinedRow(row);
      grouped.putIfAbsent(entry.planDate, () => []).add(entry);
    }
    return grouped;
  }

  Future<void> removeMealPlan(DateTime date, String mealType) async {
    final db = await _db.database;
    await db.delete(
      'meal_plans',
      where: 'plan_date = ? AND meal_type = ?',
      whereArgs: [dateKey(date), mealType],
    );
    _db.plannerVersion.value++;
  }

  Future<String> getPlannerNote(DateTime date) async {
    final db = await _db.database;
    final rows = await db.query(
      'planner_notes',
      columns: ['note'],
      where: 'plan_date = ?',
      whereArgs: [dateKey(date)],
    );
    return rows.isEmpty ? '' : rows.first['note'] as String;
  }

  Future<void> savePlannerNote(DateTime date, String note) async {
    final db = await _db.database;
    if (note.trim().isEmpty) {
      await db.delete(
        'planner_notes',
        where: 'plan_date = ?',
        whereArgs: [dateKey(date)],
      );
    } else {
      await db.insert('planner_notes', {
        'plan_date': dateKey(date),
        'note': note,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }
}
