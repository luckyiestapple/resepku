import 'package:sqflite/sqflite.dart';

import '../datasources/local/app_database.dart';
import '../datasources/remote/meal_api_service.dart';
import '../models/recipe_model.dart';

/// Repository coordinating remote recipe search, detail lookup, and SQLite
/// favorite persistence in the `recipes` table.
class RecipeRepository {
  RecipeRepository({AppDatabase? database})
    : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  Future<List<Map<String, String>>> getAreas() => MealApiService.getAreas();

  Future<List<RecipeModel>> browseRecipes({
    String query = '',
    String? area,
    String? island,
    String mealType = 'semua',
  }) => MealApiService.browseMeals(
    query: query,
    area: area,
    island: island,
    mealType: mealType,
  );

  Future<RecipeModel> getRecipeDetails(String mealId) =>
      MealApiService.getMealDetails(mealId);

  /// Upserts a recipe into the local `recipes` table while preserving its
  /// existing `is_favorite` flag unless [forceFavorite] is provided.
  Future<void> upsertRecipe(RecipeModel recipe, {bool? forceFavorite}) async {
    final db = await _db.database;
    final existing = await db.query(
      'recipes',
      columns: ['is_favorite'],
      where: 'meal_id = ?',
      whereArgs: [recipe.id],
    );
    final favorite =
        forceFavorite ??
        (existing.isNotEmpty && existing.first['is_favorite'] == 1);
    await db.insert(
      'recipes',
      recipe.toDbMap(favorite: favorite),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<bool> isFavorite(String mealId) async {
    final db = await _db.database;
    final rows = await db.query(
      'recipes',
      columns: ['is_favorite'],
      where: 'meal_id = ? AND is_favorite = 1',
      whereArgs: [mealId],
    );
    return rows.isNotEmpty;
  }

  Future<bool> toggleFavorite(RecipeModel recipe) async {
    final db = await _db.database;
    final currentlyFavorite = await isFavorite(recipe.id);
    final nextFavorite = !currentlyFavorite;

    if (!nextFavorite) {
      final referencedInPlans = (await db.query(
        'meal_plans',
        columns: ['id'],
        where: 'meal_id = ?',
        whereArgs: [recipe.id],
      )).isNotEmpty;

      if (referencedInPlans) {
        await db.update(
          'recipes',
          {
            'is_favorite': 0,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'meal_id = ?',
          whereArgs: [recipe.id],
        );
      } else {
        await db.delete(
          'recipes',
          where: 'meal_id = ?',
          whereArgs: [recipe.id],
        );
      }
    } else {
      await upsertRecipe(recipe, forceFavorite: true);
    }

    _db.favoritesVersion.value++;
    return nextFavorite;
  }

  Future<List<RecipeModel>> getFavorites() async {
    final db = await _db.database;
    final rows = await db.query(
      'recipes',
      where: 'is_favorite = 1',
      orderBy: 'updated_at DESC',
    );
    return rows.map(RecipeModel.fromMap).toList();
  }
}
