import '../datasources/local/app_database.dart';
import '../models/meal_plan_model.dart';
import '../models/recipe_model.dart';
import '../models/shopping_item_model.dart';
import 'recipe_repository.dart';

/// Repository managing automatic extraction of ingredients from recipes/meal plans
/// and persistence in the `shopping_list` SQLite table.
class ShoppingListRepository {
  ShoppingListRepository({
    AppDatabase? database,
    RecipeRepository? recipeRepository,
  }) : _db = database ?? AppDatabase.instance,
       _recipeRepo = recipeRepository ?? RecipeRepository(database: database);

  final AppDatabase _db;
  final RecipeRepository _recipeRepo;

  Future<List<ShoppingItemModel>> getShoppingList() async {
    final db = await _db.database;
    final rows = await db.query(
      'shopping_list',
      orderBy: 'is_checked ASC, id DESC',
    );
    return rows.map(ShoppingItemModel.fromMap).toList();
  }

  /// Inserts ingredients from a single [recipe] (and optionally links [mealPlanId]),
  /// skipping exact unchecked duplicates for the same recipe.
  Future<int> insertIngredientsFromRecipe(
    RecipeModel recipe, {
    int? mealPlanId,
  }) async {
    var resolved = recipe;
    if (resolved.ingredients.isEmpty && !resolved.isLocal) {
      try {
        resolved = await _recipeRepo.getRecipeDetails(resolved.id);
      } catch (_) {
        // Keep empty if offline.
      }
    }
    if (resolved.ingredients.isEmpty) return 0;

    await _recipeRepo.upsertRecipe(resolved);
    final db = await _db.database;

    final existingRows = await db.query(
      'shopping_list',
      columns: ['ingredient', 'measure'],
      where: 'recipe_name = ? AND is_checked = 0',
      whereArgs: [resolved.name],
    );
    final existingKeys = existingRows
        .map(
          (row) =>
              '${(row['ingredient'] as String).trim().toLowerCase()}|${(row['measure'] as String).trim().toLowerCase()}',
        )
        .toSet();

    final batch = db.batch();
    final nowIso = DateTime.now().toIso8601String();
    var addedCount = 0;

    for (final item in resolved.ingredients) {
      if (item.ingredient.isEmpty) continue;
      final key =
          '${item.ingredient.toLowerCase()}|${item.measure.toLowerCase()}';
      if (existingKeys.contains(key)) continue;
      existingKeys.add(key);

      batch.insert('shopping_list', {
        'ingredient': item.ingredient,
        'measure': item.measure,
        'recipe_name': resolved.name,
        'meal_id': resolved.id,
        'meal_plan_id': mealPlanId,
        'created_at': nowIso,
      });
      addedCount++;
    }

    if (addedCount > 0) {
      await batch.commit(noResult: true);
      _db.shoppingListVersion.value++;
    }
    return addedCount;
  }

  Future<int> generateFromMealPlans(List<MealPlanModel> plans) async {
    var totalAdded = 0;
    for (final plan in plans) {
      totalAdded += await insertIngredientsFromRecipe(
        plan.recipe,
        mealPlanId: plan.id,
      );
    }
    return totalAdded;
  }

  Future<void> addManualItem(String ingredient, String measure) async {
    final cleanIngredient = ingredient.trim();
    if (cleanIngredient.isEmpty) return;
    final db = await _db.database;
    await db.insert('shopping_list', {
      'ingredient': cleanIngredient,
      'measure': measure.trim(),
      'recipe_name': 'Tambahan manual',
      'meal_id': null,
      'meal_plan_id': null,
      'created_at': DateTime.now().toIso8601String(),
    });
    _db.shoppingListVersion.value++;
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

  Future<void> setItemsChecked(List<int> ids, bool checked) async {
    if (ids.isEmpty) return;
    final db = await _db.database;
    final batch = db.batch();
    for (final id in ids) {
      batch.update(
        'shopping_list',
        {'is_checked': checked ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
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
