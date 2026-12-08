import 'package:flutter/foundation.dart';

import '../../core/utils/recipe_labels.dart';
import '../datasources/local/app_database.dart';
import '../models/recipe_model.dart';

/// Repository querying pre-populated offline SQLite `recipes` and per-user
/// `favorites` without any external API dependencies.
class RecipeRepository {
  RecipeRepository({AppDatabase? database})
    : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  Future<List<Map<String, String>>> getAreas() async {
    try {
      final db = await _db.database;
      final rows = await db.rawQuery(
        "SELECT DISTINCT area FROM recipes WHERE area IS NOT NULL AND area != ''",
      );
      final areas = rows
          .map((row) => (row['area'] ?? '').toString())
          .where((area) => area.isNotEmpty)
          .map((area) => {'area': area, 'country': areaLabel(area)})
          .toList();
      areas.sort((a, b) => a['country']!.compareTo(b['country']!));
      return areas;
    } catch (e, st) {
      debugPrint('RecipeRepository.getAreas failed: $e\n$st');
      rethrow;
    }
  }

  Future<List<RecipeModel>> browseRecipes({
    String query = '',
    String? area,
    String? island,
    String mealType = 'semua',
  }) async {
    final db = await _db.database;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isNotEmpty) {
      final likePattern = '%$cleanQuery%';
      whereClauses.add(
        '(LOWER(name) LIKE ? OR LOWER(region) LIKE ? OR LOWER(island) LIKE ? '
        'OR LOWER(category) LIKE ? OR LOWER(area) LIKE ?)',
      );
      whereArgs.addAll([
        likePattern,
        likePattern,
        likePattern,
        likePattern,
        likePattern,
      ]);
    }

    if (area != null && area.isNotEmpty && area != 'semua') {
      whereClauses.add('area = ?');
      whereArgs.add(area);
    }

    if (island != null && island.isNotEmpty && island != 'semua') {
      whereClauses.add('island = ?');
      whereArgs.add(island);
    }

    if (mealType != 'semua') {
      whereClauses.add('LOWER(meal_type) = ?');
      whereArgs.add(mealType.toLowerCase());
    }

    try {
      final rows = await db.query(
        'recipes',
        where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
        whereArgs: whereArgs.isEmpty ? null : whereArgs,
        orderBy: "CASE WHEN area = 'Indonesian' THEN 0 ELSE 1 END, name ASC",
      );
      return rows.map(RecipeModel.fromMap).toList();
    } catch (e, st) {
      debugPrint('RecipeRepository.browseRecipes failed: $e\n$st');
      rethrow;
    }
  }

  Future<RecipeModel> getRecipeDetails(String mealId) async {
    final db = await _db.database;
    final rows = await db.query(
      'recipes',
      where: 'meal_id = ?',
      whereArgs: [mealId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw Exception('Resep tidak ditemukan di database lokal.');
    }
    return RecipeModel.fromMap(rows.first);
  }

  /// Inserts or updates a recipe in the shared `recipes` table without firing
  /// `ON DELETE CASCADE` on `favorites` or `meal_plans`.
  Future<void> upsertRecipe(RecipeModel recipe) async {
    final db = await _db.database;
    final data = recipe.toDbMap(favorite: false);
    final existing = await db.query(
      'recipes',
      columns: ['meal_id'],
      where: 'meal_id = ?',
      whereArgs: [recipe.id],
      limit: 1,
    );

    if (existing.isEmpty) {
      await db.insert('recipes', data);
    } else {
      data.remove('meal_id');
      data.remove('is_favorite');
      await db.update(
        'recipes',
        data,
        where: 'meal_id = ?',
        whereArgs: [recipe.id],
      );
    }
  }

  Future<bool> isFavorite(String mealId, {required int userId}) async {
    final db = await _db.database;
    final rows = await db.query(
      'favorites',
      columns: ['meal_id'],
      where: 'user_id = ? AND meal_id = ?',
      whereArgs: [userId, mealId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> toggleFavorite(
    RecipeModel recipe, {
    required int userId,
  }) async {
    final db = await _db.database;
    final currentlyFavorite = await isFavorite(recipe.id, userId: userId);
    final nextFavorite = !currentlyFavorite;

    if (!nextFavorite) {
      await db.delete(
        'favorites',
        where: 'user_id = ? AND meal_id = ?',
        whereArgs: [userId, recipe.id],
      );
    } else {
      await upsertRecipe(recipe);
      await db.insert('favorites', {
        'user_id': userId,
        'meal_id': recipe.id,
        'created_at': DateTime.now().toIso8601String(),
      });
    }

    _db.favoritesVersion.value++;
    return nextFavorite;
  }

  Future<List<RecipeModel>> getFavorites({required int userId}) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      '''
      SELECT r.*, 1 AS is_favorite
      FROM recipes r
      INNER JOIN favorites f ON f.meal_id = r.meal_id
      WHERE f.user_id = ?
      ORDER BY f.created_at DESC
      ''',
      [userId],
    );
    return rows.map(RecipeModel.fromMap).toList();
  }
}
