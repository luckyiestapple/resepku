import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/utils/measure_parser.dart';
import '../datasources/local/app_database.dart';
import '../models/meal_plan_model.dart';
import '../models/recipe_model.dart';
import '../models/shopping_item_model.dart';

/// Repository managing per-user smart-merged SQLite `shopping_list` rows and
/// `shopping_contributions` synchronized with Meal Planner slots and manual items.
class ShoppingListRepository {
  ShoppingListRepository({AppDatabase? database})
    : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  static String mealSlotPrefix(String mealType) {
    switch (mealType.toLowerCase()) {
      case 'sarapan':
        return 'Sarapan';
      case 'makan siang':
        return 'Siang';
      case 'makan malam':
        return 'Malam';
      default:
        return mealType;
    }
  }

  Future<List<ShoppingItemModel>> getShoppingList({required int userId}) async {
    final db = await _db.database;
    final rows = await db.query(
      'shopping_list',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_checked ASC, nama_bahan ASC',
    );
    return rows.map(ShoppingItemModel.fromMap).toList();
  }

  /// Adds and smart-merges all ingredients of a [recipe] scheduled for [mealPlanId].
  Future<int> addContributionsForMealPlan(
    DatabaseExecutor db, {
    required int userId,
    required int mealPlanId,
    required String mealType,
    required RecipeModel recipe,
  }) async {
    final sourceLabel = '${mealSlotPrefix(mealType)}: ${recipe.name}';
    var added = 0;
    for (final item in recipe.ingredients) {
      if (item.ingredient.trim().isEmpty) continue;
      final parsed = MeasureParser.parse(item.measure);
      await _mergeIngredient(
        db,
        userId: userId,
        namaBahan: item.ingredient,
        jumlah: parsed.quantity,
        satuan: parsed.unit,
        isNumeric: parsed.isNumeric,
        sourceLabel: sourceLabel,
        mealPlanId: mealPlanId,
      );
      added++;
    }
    return added;
  }

  /// Subtracts/removes contributions belonging to [mealPlanId], updating remaining
  /// totals and deleting any `shopping_list` rows whose quantity drops to 0.
  Future<void> removeContributionsForMealPlan(
    DatabaseExecutor db,
    int mealPlanId,
  ) async {
    final affectedRows = await db.query(
      'shopping_contributions',
      columns: ['DISTINCT shopping_item_id'],
      where: 'meal_plan_id = ?',
      whereArgs: [mealPlanId],
    );
    final affectedIds = affectedRows
        .map((row) => row['shopping_item_id'] as int)
        .toList();

    await db.delete(
      'shopping_contributions',
      where: 'meal_plan_id = ?',
      whereArgs: [mealPlanId],
    );

    for (final itemId in affectedIds) {
      await _recalculateShoppingRow(db, itemId);
    }
  }

  Future<int> generateFromMealPlans(
    List<MealPlanModel> plans, {
    required int userId,
  }) async {
    if (plans.isEmpty) return 0;
    final db = await _db.database;
    var added = 0;

    await db.transaction((txn) async {
      for (final plan in plans) {
        final planId = plan.id;
        if (planId == null) continue;
        final existingContrib = await txn.query(
          'shopping_contributions',
          columns: ['id'],
          where: 'meal_plan_id = ?',
          whereArgs: [planId],
          limit: 1,
        );
        if (existingContrib.isNotEmpty) continue;
        added += await addContributionsForMealPlan(
          txn,
          userId: userId,
          mealPlanId: planId,
          mealType: plan.mealType,
          recipe: plan.recipe,
        );
      }
    });

    if (added > 0) {
      _db.shoppingListVersion.value++;
    }
    return added;
  }

  Future<void> addManualItem(
    String namaBahan,
    String rawMeasure, {
    required int userId,
  }) async {
    final cleanName = namaBahan.trim();
    if (cleanName.isEmpty) return;
    final parsed = MeasureParser.parse(rawMeasure);
    final db = await _db.database;

    await db.transaction((txn) async {
      await _mergeIngredient(
        txn,
        userId: userId,
        namaBahan: cleanName,
        jumlah: parsed.quantity,
        satuan: parsed.unit,
        isNumeric: parsed.isNumeric,
        sourceLabel: 'Tambahan manual',
        mealPlanId: null,
      );
    });
    _db.shoppingListVersion.value++;
  }

  Future<void> _mergeIngredient(
    DatabaseExecutor db, {
    required int userId,
    required String namaBahan,
    required double jumlah,
    required String satuan,
    required bool isNumeric,
    required String sourceLabel,
    required int? mealPlanId,
  }) async {
    final cleanName = namaBahan.trim();
    final normName = cleanName.toLowerCase();
    final normUnit = satuan.trim().toLowerCase();

    final existing = await db.query(
      'shopping_list',
      where: 'user_id = ? AND normalized_name = ? AND satuan = ?',
      whereArgs: [userId, normName, normUnit],
      limit: 1,
    );

    int shoppingItemId;
    if (existing.isEmpty) {
      shoppingItemId = await db.insert('shopping_list', {
        'user_id': userId,
        'nama_bahan': cleanName,
        'normalized_name': normName,
        'jumlah': jumlah,
        'satuan': normUnit,
        'is_numeric': isNumeric ? 1 : 0,
        'used_in_recipes': sourceLabel,
        'is_checked': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    } else {
      shoppingItemId = existing.first['id'] as int;
    }

    await db.insert('shopping_contributions', {
      'shopping_item_id': shoppingItemId,
      'meal_plan_id': mealPlanId,
      'source_label': sourceLabel,
      'jumlah': jumlah,
      'is_numeric': isNumeric ? 1 : 0,
    });

    if (existing.isNotEmpty) {
      await _recalculateShoppingRow(
        db,
        shoppingItemId,
        resetCheckedOnIncrease: true,
      );
    }
  }

  Future<void> _recalculateShoppingRow(
    DatabaseExecutor db,
    int shoppingItemId, {
    bool resetCheckedOnIncrease = false,
  }) async {
    final contributions = await db.query(
      'shopping_contributions',
      where: 'shopping_item_id = ?',
      whereArgs: [shoppingItemId],
      orderBy: 'id ASC',
    );

    if (contributions.isEmpty) {
      await db.delete(
        'shopping_list',
        where: 'id = ?',
        whereArgs: [shoppingItemId],
      );
      return;
    }

    var totalQty = 0.0;
    final labels = <String>[];
    for (final row in contributions) {
      totalQty += (row['jumlah'] as num).toDouble();
      final label = (row['source_label'] ?? '').toString().trim();
      if (label.isNotEmpty && !labels.contains(label)) {
        labels.add(label);
      }
    }

    if (totalQty <= 0.0001) {
      await db.delete(
        'shopping_list',
        where: 'id = ?',
        whereArgs: [shoppingItemId],
      );
      return;
    }

    final updates = <String, Object?>{
      'jumlah': totalQty,
      'used_in_recipes': labels.join(', '),
    };
    if (resetCheckedOnIncrease) {
      updates['is_checked'] = 0;
    }

    await db.update(
      'shopping_list',
      updates,
      where: 'id = ?',
      whereArgs: [shoppingItemId],
    );
  }

  /// Toggles an item's checked status for [userId] in SQLite. If at least one
  /// item exists and every item for [userId] is now checked, deletes all rows
  /// for [userId] from `shopping_list` and returns `true`.
  Future<bool> toggleCheck(
    ShoppingItemModel item, {
    required int userId,
  }) async {
    try {
      final db = await _db.database;
      final nextChecked = item.isChecked ? 0 : 1;
      var autoReset = false;

      await db.transaction((txn) async {
        await txn.update(
          'shopping_list',
          {'is_checked': nextChecked},
          where: 'id = ? AND user_id = ?',
          whereArgs: [item.id, userId],
        );

        if (nextChecked == 1) {
          final totalCount =
              Sqflite.firstIntValue(
                await txn.rawQuery(
                  'SELECT COUNT(*) FROM shopping_list WHERE user_id = ?',
                  [userId],
                ),
              ) ??
              0;
          final uncheckedCount =
              Sqflite.firstIntValue(
                await txn.rawQuery(
                  'SELECT COUNT(*) FROM shopping_list WHERE user_id = ? AND is_checked = 0',
                  [userId],
                ),
              ) ??
              0;

          if (totalCount > 0 && uncheckedCount == 0) {
            await txn.delete(
              'shopping_list',
              where: 'user_id = ?',
              whereArgs: [userId],
            );
            autoReset = true;
          }
        }
      });

      _db.shoppingListVersion.value++;
      return autoReset;
    } catch (e, st) {
      debugPrint('ShoppingListRepository.toggleCheck failed: $e\n$st');
      rethrow;
    }
  }

  Future<void> deleteItem(int id, {required int userId}) async {
    final db = await _db.database;
    await db.delete(
      'shopping_list',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
    _db.shoppingListVersion.value++;
  }

  Future<void> deleteCheckedItems({required int userId}) async {
    final db = await _db.database;
    await db.delete(
      'shopping_list',
      where: 'user_id = ? AND is_checked = 1',
      whereArgs: [userId],
    );
    _db.shoppingListVersion.value++;
  }

  Future<void> clearAllItems({required int userId}) async {
    final db = await _db.database;
    await db.delete(
      'shopping_list',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    _db.shoppingListVersion.value++;
  }
}
