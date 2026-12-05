import 'package:sqflite/sqflite.dart';

import '../../core/utils/recipe_labels.dart';
import '../datasources/local/app_database.dart';
import '../datasources/local/indonesian_recipes_data.dart';
import '../models/meal_plan_model.dart';
import '../models/recipe_model.dart';
import 'recipe_repository.dart';
import 'shopping_list_repository.dart';

/// Repository managing weekly/daily `meal_plans` in SQLite, automatically keeping
/// `shopping_list` in sync on every add, replace, or remove, and running initial
/// 10-meal Indonesian menu seeding on first launch.
class MealPlanRepository {
  MealPlanRepository({
    AppDatabase? database,
    RecipeRepository? recipeRepository,
    ShoppingListRepository? shoppingRepository,
  }) : _db = database ?? AppDatabase.instance,
       _recipeRepo = recipeRepository ?? RecipeRepository(database: database),
       _shoppingRepo =
           shoppingRepository ?? ShoppingListRepository(database: database);

  static Future<void>? _seedFuture;

  final AppDatabase _db;
  final RecipeRepository _recipeRepo;
  final ShoppingListRepository _shoppingRepo;

  /// Seeds 10 initial Nusantara menu schedules (Sarapan, Makan Siang, Makan Malam)
  /// using [saveMealPlan] on first launch so `shopping_list` is automatically
  /// populated and smart-merged right away.
  Future<void> seedInitialPlansIfNeeded() {
    return _seedFuture ??= _runSeedIfNeeded();
  }

  Future<void> _runSeedIfNeeded() async {
    final db = await _db.database;
    final meta = await db.query(
      'app_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['initial_seed_done'],
      limit: 1,
    );
    if (meta.isNotEmpty && meta.first['value'] == '1') {
      return;
    }

    final existingPlans =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM meal_plans'),
        ) ??
        0;
    if (existingPlans > 0) {
      await db.insert('app_meta', {
        'key': 'initial_seed_done',
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return;
    }

    final monday = mondayOfWeek(DateTime.now());
    RecipeModel recipeById(String id) => RecipeModel.fromMap(
      indonesianRecipes.firstWhere((item) => item['id'] == id),
    );

    final initialSchedule = <({int dayOffset, String mealType, String recipeId})>[
      (dayOffset: 0, mealType: 'Sarapan', recipeId: 'lokal_nasi_goreng'),
      (dayOffset: 0, mealType: 'Makan Siang', recipeId: 'lokal_soto_ayam'),
      (dayOffset: 0, mealType: 'Makan Malam', recipeId: 'lokal_bakso'),
      (dayOffset: 1, mealType: 'Sarapan', recipeId: 'lokal_tinutuan'),
      (dayOffset: 1, mealType: 'Makan Siang', recipeId: 'lokal_rendang'),
      (dayOffset: 1, mealType: 'Makan Malam', recipeId: 'lokal_sate_ayam'),
      (dayOffset: 2, mealType: 'Sarapan', recipeId: 'lokal_lumpia_semarang'),
      (dayOffset: 2, mealType: 'Makan Siang', recipeId: 'lokal_gado_gado'),
      (dayOffset: 2, mealType: 'Makan Malam', recipeId: 'lokal_mie_aceh'),
      (dayOffset: 3, mealType: 'Makan Siang', recipeId: 'lokal_rawon'),
    ];

    for (final entry in initialSchedule) {
      await saveMealPlan(
        monday.add(Duration(days: entry.dayOffset)),
        entry.mealType,
        recipeById(entry.recipeId),
      );
    }

    await db.insert('app_meta', {
      'key': 'initial_seed_done',
      'value': '1',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Saves (or replaces) a recipe in [mealType] on [date], automatically
  /// subtracting any replaced recipe's ingredients and adding/merging the new ones.
  Future<void> saveMealPlan(
    DateTime date,
    String mealType,
    RecipeModel recipe,
  ) async {
    final resolved = recipe.ingredients.isEmpty && !recipe.isLocal
        ? await _safeFetchDetails(recipe)
        : recipe;

    await _recipeRepo.upsertRecipe(resolved);
    final db = await _db.database;
    final key = dateKey(date);

    await db.transaction((txn) async {
      final existing = await txn.query(
        'meal_plans',
        columns: ['id'],
        where: 'plan_date = ? AND meal_type = ?',
        whereArgs: [key, mealType],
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
        'plan_date': key,
        'meal_type': mealType,
        'meal_id': resolved.id,
      });

      await _shoppingRepo.addContributionsForMealPlan(
        txn,
        mealPlanId: newPlanId,
        mealType: mealType,
        recipe: resolved,
      );
    });

    _db.plannerVersion.value++;
    _db.shoppingListVersion.value++;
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

  /// Removes the scheduled meal for [mealType] on [date] and subtracts its
  /// ingredient quantities from `shopping_list` (deleting rows that drop to 0).
  Future<void> removeMealPlan(DateTime date, String mealType) async {
    final db = await _db.database;
    final key = dateKey(date);

    await db.transaction((txn) async {
      final existing = await txn.query(
        'meal_plans',
        columns: ['id'],
        where: 'plan_date = ? AND meal_type = ?',
        whereArgs: [key, mealType],
        limit: 1,
      );
      if (existing.isEmpty) return;

      final planId = existing.first['id'] as int;
      await _shoppingRepo.removeContributionsForMealPlan(txn, planId);
      await txn.delete('meal_plans', where: 'id = ?', whereArgs: [planId]);
    });

    _db.plannerVersion.value++;
    _db.shoppingListVersion.value++;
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
