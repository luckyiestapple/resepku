import 'package:sqflite/sqflite.dart';

import '../../../core/utils/measure_parser.dart';
import '../datasources/local/app_database.dart';
import '../models/meal_plan_model.dart';
import '../models/recipe_model.dart';
import '../models/shopping_item_model.dart';
import 'recipe_repository.dart';

/// Repository managing smart-merged SQLite `shopping_list` rows and
/// `shopping_contributions` across Meal Planner slots, single recipes, and manual items.
class ShoppingListRepository {
  ShoppingListRepository({
    AppDatabase? database,
    RecipeRepository? recipeRepository,
  }) : _db = database ?? AppDatabase.instance,
       _recipeRepo = recipeRepository ?? RecipeRepository(database: database);

  final AppDatabase _db;
  final RecipeRepository _recipeRepo;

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

  Future<List<ShoppingItemModel>> getShoppingList() async {
    final db = await _db.database;
    final rows = await db.query(
      'shopping_list',
      orderBy: 'is_checked ASC, nama_bahan ASC',
    );
    return rows.map(ShoppingItemModel.fromMap).toList();
  }

  /// Adds and smart-merges all ingredients of a [recipe] scheduled for [mealPlanId].
  Future<int> addContributionsForMealPlan(
    DatabaseExecutor db, {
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

  /// Inserts ingredients from a single recipe detail screen into `shopping_list`,
  /// merging with existing matching `(nama_bahan, satuan)` rows.
  Future<int> insertIngredientsFromRecipe(RecipeModel recipe) async {
    var resolved = recipe;
    if (resolved.ingredients.isEmpty && !resolved.isLocal) {
      try {
        resolved = await _recipeRepo.getRecipeDetails(resolved.id);
      } catch (_) {
        // Keep empty if offline.
      }
    }
    if (resolved.ingredients.isEmpty) return 0;

    final db = await _db.database;
    final sourceLabel = 'Resep: ${resolved.name}';
    var addedCount = 0;

    await db.transaction((txn) async {
      for (final item in resolved.ingredients) {
        if (item.ingredient.trim().isEmpty) continue;
        final parsed = MeasureParser.parse(item.measure);
        final normName = item.ingredient.trim().toLowerCase();

        final alreadyFromSameRecipe = await txn.rawQuery(
          '''
          SELECT sc.id
          FROM shopping_contributions sc
          INNER JOIN shopping_list sl ON sl.id = sc.shopping_item_id
          WHERE sl.normalized_name = ?
            AND sl.satuan = ?
            AND sc.meal_plan_id IS NULL
            AND sc.source_label = ?
          LIMIT 1
          ''',
          [normName, parsed.unit, sourceLabel],
        );
        if (alreadyFromSameRecipe.isNotEmpty) continue;

        await _mergeIngredient(
          txn,
          namaBahan: item.ingredient,
          jumlah: parsed.quantity,
          satuan: parsed.unit,
          isNumeric: parsed.isNumeric,
          sourceLabel: sourceLabel,
          mealPlanId: null,
        );
        addedCount++;
      }
    });

    if (addedCount > 0) {
      _db.shoppingListVersion.value++;
    }
    return addedCount;
  }

  Future<int> generateFromMealPlans(List<MealPlanModel> plans) async {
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

  Future<void> addManualItem(String namaBahan, String rawMeasure) async {
    final cleanName = namaBahan.trim();
    if (cleanName.isEmpty) return;
    final parsed = MeasureParser.parse(rawMeasure);
    final db = await _db.database;

    await db.transaction((txn) async {
      await _mergeIngredient(
        txn,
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
      where: 'normalized_name = ? AND satuan = ?',
      whereArgs: [normName, normUnit],
      limit: 1,
    );

    int shoppingItemId;
    if (existing.isEmpty) {
      shoppingItemId = await db.insert('shopping_list', {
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

  Future<void> toggleCheck(ShoppingItemModel item) async {
    final db = await _db.database;
    await db.update(
      'shopping_list',
      {'is_checked': item.isChecked ? 0 : 1},
      where: 'id = ?',
      whereArgs: [item.id],
    );
    _db.shoppingListVersion.value++;
  }

  Future<void> deleteItem(int id) async {
    final db = await _db.database;
    await db.delete('shopping_list', where: 'id = ?', whereArgs: [id]);
    _db.shoppingListVersion.value++;
  }

  Future<void> deleteCheckedItems() async {
    final db = await _db.database;
    await db.delete('shopping_list', where: 'is_checked = 1');
    _db.shoppingListVersion.value++;
  }

  Future<void> clearAllItems() async {
    final db = await _db.database;
    await db.delete('shopping_list');
    _db.shoppingListVersion.value++;
  }
}
