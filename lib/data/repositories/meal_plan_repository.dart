import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/utils/recipe_labels.dart';
import '../datasources/local/app_database.dart';
import '../models/meal_plan_model.dart';
import '../models/recipe_model.dart';
import 'recipe_repository.dart';
import 'shopping_list_repository.dart';

/// Repository managing per-user weekly/daily `meal_plans` in SQLite and
/// automatically keeping `shopping_list` in sync on every add, replace, or remove.
class MealPlanRepository {
  MealPlanRepository({
    AppDatabase? database,
    RecipeRepository? recipeRepository,
    ShoppingListRepository? shoppingRepository,
  }) : _db = database ?? AppDatabase.instance,
       _recipeRepo = recipeRepository ?? RecipeRepository(database: database),
       _shoppingRepo =
           shoppingRepository ?? ShoppingListRepository(database: database);

  final AppDatabase _db;
  final RecipeRepository _recipeRepo;
  final ShoppingListRepository _shoppingRepo;

  /// Saves (or replaces) a recipe in [mealType] on [date] for [userId],
  /// automatically subtracting any replaced recipe's ingredients and adding/merging
  /// the new ones to `shopping_list`.
  Future<void> saveMealPlan(
    DateTime date,
    String mealType,
    RecipeModel recipe, {
    required int userId,
  }) async {
    try {
      final resolved = recipe.ingredients.isEmpty
          ? await _safeFetchDetails(recipe)
          : recipe;

      await _recipeRepo.upsertRecipe(resolved);
      final db = await _db.database;
      final normalizedDate = dateKey(dateOnly(date));

      await db.transaction((txn) async {
        final existing = await txn.query(
          'meal_plans',
          columns: ['id'],
          where: 'user_id = ? AND plan_date = ? AND meal_type = ?',
          whereArgs: [userId, normalizedDate, mealType],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          final oldPlanId = existing.first['id'] as int;
          await _shoppingRepo.removeContributionsForMealPlan(txn, oldPlanId);
          await txn.delete(
            'meal_plans',
            where: 'id = ?',
            whereArgs: [oldPlanId],
          );
        }

        final newPlanId = await txn.insert('meal_plans', {
          'user_id': userId,
          'plan_date': normalizedDate,
          'meal_type': mealType,
          'meal_id': resolved.id,
        });

        await _shoppingRepo.addContributionsForMealPlan(
          txn,
          userId: userId,
          mealPlanId: newPlanId,
          mealType: mealType,
          recipe: resolved,
        );
      });

      _db.plannerVersion.value++;
      _db.shoppingListVersion.value++;
    } catch (e, st) {
      debugPrint('MealPlanRepository.saveMealPlan failed: $e\n$st');
      rethrow;
    }
  }

  Future<RecipeModel> _safeFetchDetails(RecipeModel fallback) async {
    try {
      return await _recipeRepo.getRecipeDetails(fallback.id);
    } catch (e, st) {
      debugPrint('MealPlanRepository._safeFetchDetails failed: $e\n$st');
      return fallback;
    }
  }

  Future<Map<String, List<MealPlanModel>>> getMealPlansInRange(
    DateTime start,
    DateTime end, {
    required int userId,
  }) async {
    try {
      final db = await _db.database;
      final startKey = dateKey(dateOnly(start));
      final endKey = dateKey(dateOnly(end));

      final rows = await db.rawQuery(
        '''
        SELECT
          mp.id AS plan_id,
          mp.plan_date,
          mp.meal_type AS plan_meal_type,
          r.meal_id,
          r.name,
          r.category,
          r.area,
          r.region,
          r.island,
          r.meal_type AS recipe_meal_type,
          r.thumb,
          r.instructions,
          r.ingredients_json,
          r.is_favorite,
          r.updated_at
        FROM meal_plans mp
        INNER JOIN recipes r ON r.meal_id = mp.meal_id
        WHERE mp.user_id = ? AND mp.plan_date >= ? AND mp.plan_date <= ?
        ORDER BY mp.plan_date ASC, mp.meal_type ASC
        ''',
        [userId, startKey, endKey],
      );

      final grouped = <String, List<MealPlanModel>>{};
      for (final row in rows) {
        final entry = MealPlanModel.fromJoinedRow(row);
        grouped.putIfAbsent(entry.planDate, () => []).add(entry);
      }
      return grouped;
    } catch (e, st) {
      debugPrint('MealPlanRepository.getMealPlansInRange failed: $e\n$st');
      rethrow;
    }
  }

  /// Removes the scheduled meal for [mealType] on [date] for [userId] and
  /// subtracts its ingredient quantities from `shopping_list`.
  Future<void> removeMealPlan(
    DateTime date,
    String mealType, {
    required int userId,
  }) async {
    try {
      final db = await _db.database;
      final normalizedDate = dateKey(dateOnly(date));

      await db.transaction((txn) async {
        final existing = await txn.query(
          'meal_plans',
          columns: ['id'],
          where: 'user_id = ? AND plan_date = ? AND meal_type = ?',
          whereArgs: [userId, normalizedDate, mealType],
          limit: 1,
        );
        if (existing.isEmpty) return;

        final planId = existing.first['id'] as int;
        await _shoppingRepo.removeContributionsForMealPlan(txn, planId);
        await txn.delete('meal_plans', where: 'id = ?', whereArgs: [planId]);
      });

      _db.plannerVersion.value++;
      _db.shoppingListVersion.value++;
    } catch (e, st) {
      debugPrint('MealPlanRepository.removeMealPlan failed: $e\n$st');
      rethrow;
    }
  }

  Future<String> getPlannerNote(DateTime date, {required int userId}) async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        'planner_notes',
        columns: ['note'],
        where: 'user_id = ? AND plan_date = ?',
        whereArgs: [userId, dateKey(dateOnly(date))],
      );
      return rows.isEmpty ? '' : rows.first['note'] as String;
    } catch (e, st) {
      debugPrint('MealPlanRepository.getPlannerNote failed: $e\n$st');
      rethrow;
    }
  }

  Future<void> savePlannerNote(
    DateTime date,
    String note, {
    required int userId,
  }) async {
    try {
      final db = await _db.database;
      final normalizedDate = dateKey(dateOnly(date));
      if (note.trim().isEmpty) {
        await db.delete(
          'planner_notes',
          where: 'user_id = ? AND plan_date = ?',
          whereArgs: [userId, normalizedDate],
        );
      } else {
        await db.insert('planner_notes', {
          'user_id': userId,
          'plan_date': normalizedDate,
          'note': note,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    } catch (e, st) {
      debugPrint('MealPlanRepository.savePlannerNote failed: $e\n$st');
      rethrow;
    }
  }
}
