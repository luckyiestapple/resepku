import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();
  Database? _database;

  Future<Database> get database async => _database ??= await _openDatabase();

  Future<Database> _openDatabase() async {
    final path = join(await getDatabasesPath(), 'resepku.db');
    return openDatabase(
      path,
      version: 4,
      onCreate: _createDatabase,
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) await _createFavoritesTable(db);
        if (oldVersion < 3) await _createPlannerTable(db);
        if (oldVersion < 4) {
          await _createCalendarTables(db);
          final oldPlans = await db.query('meal_plan');
          final today = DateTime.now();
          final monday = DateTime(
            today.year,
            today.month,
            today.day,
          ).subtract(Duration(days: today.weekday - 1));
          for (final plan in oldPlans) {
            final date = monday.add(Duration(days: plan['day_index'] as int));
            await db.insert('calendar_meal_plan', {
              'plan_date': _dateKey(date),
              'meal_type': plan['meal_type'],
              'meal_id': plan['meal_id'],
              'name': plan['name'],
              'thumb': plan['thumb'],
              'recipe_json': plan['recipe_json'],
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
      },
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''CREATE TABLE shopping_list (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      ingredient TEXT NOT NULL,
      measure TEXT NOT NULL,
      recipe_name TEXT NOT NULL,
      is_checked INTEGER NOT NULL DEFAULT 0)''');
    await _createFavoritesTable(db);
    await _createCalendarTables(db);
  }

  Future<void> _createFavoritesTable(DatabaseExecutor db) => db.execute('''
    CREATE TABLE IF NOT EXISTS favorites (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      meal_id TEXT UNIQUE NOT NULL,
      name TEXT NOT NULL,
      category TEXT NOT NULL,
      area TEXT NOT NULL,
      thumb TEXT NOT NULL,
      instructions TEXT NOT NULL,
      ingredients_json TEXT NOT NULL)
  ''');

  Future<void> _createPlannerTable(DatabaseExecutor db) => db.execute('''
    CREATE TABLE IF NOT EXISTS meal_plan (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      day_index INTEGER NOT NULL,
      meal_type TEXT NOT NULL,
      meal_id TEXT NOT NULL,
      name TEXT NOT NULL,
      thumb TEXT NOT NULL,
      recipe_json TEXT NOT NULL,
      UNIQUE(day_index, meal_type))
  ''');

  Future<void> _createCalendarTables(DatabaseExecutor db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS calendar_meal_plan (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      plan_date TEXT NOT NULL,
      meal_type TEXT NOT NULL,
      meal_id TEXT NOT NULL,
      name TEXT NOT NULL,
      thumb TEXT NOT NULL,
      recipe_json TEXT NOT NULL,
      UNIQUE(plan_date, meal_type))''');
    await db.execute('''CREATE TABLE IF NOT EXISTS planner_notes (
      plan_date TEXT PRIMARY KEY,
      note TEXT NOT NULL DEFAULT '')''');
  }

  Future<void> insertIngredientsFromRecipe(
    String recipeName,
    List<Map<String, dynamic>> ingredients,
  ) async {
    final db = await database;
    final batch = db.batch();
    for (final item in ingredients) {
      batch.insert('shopping_list', {
        'ingredient': item['ingredient'] ?? '',
        'measure': item['measure'] ?? '',
        'recipe_name': recipeName,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getShoppingList() async => (await database)
      .query('shopping_list', orderBy: 'is_checked ASC, id DESC');

  Future<void> toggleCheck(int id, int current) async =>
      (await database).update(
        'shopping_list',
        {'is_checked': current == 0 ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<void> deleteCheckedItems() async =>
      (await database).delete('shopping_list', where: 'is_checked = 1');

  Future<bool> isFavorite(String mealId) async => (await (await database).query(
    'favorites',
    where: 'meal_id = ?',
    whereArgs: [mealId],
  )).isNotEmpty;

  Future<bool> toggleFavorite(Map<String, dynamic> recipe) async {
    final db = await database;
    final id = recipe['id'].toString();
    if (await isFavorite(id)) {
      await db.delete('favorites', where: 'meal_id = ?', whereArgs: [id]);
      return false;
    }
    await db.insert('favorites', {
      'meal_id': id,
      'name': recipe['name'] ?? '',
      'category': recipe['category'] ?? '-',
      'area': recipe['area'] ?? '-',
      'thumb': recipe['thumb'] ?? '',
      'instructions': recipe['instructions'] ?? '',
      'ingredients_json': jsonEncode(recipe['ingredients'] ?? []),
    });
    return true;
  }

  Future<List<Map<String, dynamic>>> getFavorites() async {
    final rows = await (await database).query('favorites', orderBy: 'id DESC');
    return rows
        .map(
          (row) => {
            'id': row['meal_id'],
            'name': row['name'],
            'category': row['category'],
            'area': row['area'],
            'thumb': row['thumb'],
            'instructions': row['instructions'],
            'ingredients':
                (jsonDecode(row['ingredients_json'] as String) as List)
                    .map((item) => Map<String, dynamic>.from(item as Map))
                    .toList(),
          },
        )
        .toList();
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> saveMealPlan(
    DateTime date,
    String mealType,
    Map<String, dynamic> recipe,
  ) async {
    await (await database).insert('calendar_meal_plan', {
      'plan_date': _dateKey(date),
      'meal_type': mealType,
      'meal_id': recipe['id'].toString(),
      'name': recipe['name'] ?? '',
      'thumb': recipe['thumb'] ?? '',
      'recipe_json': jsonEncode(recipe),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getMealPlan(DateTime date) async {
    final rows = await (await database).query(
      'calendar_meal_plan',
      where: 'plan_date = ?',
      whereArgs: [_dateKey(date)],
      orderBy: 'meal_type',
    );
    return rows
        .map(
          (row) => {
            ...row,
            'recipe': Map<String, dynamic>.from(
              jsonDecode(row['recipe_json'] as String) as Map,
            ),
          },
        )
        .toList();
  }

  Future<void> removeMealPlan(DateTime date, String mealType) async =>
      (await database).delete(
        'calendar_meal_plan',
        where: 'plan_date = ? AND meal_type = ?',
        whereArgs: [_dateKey(date), mealType],
      );

  Future<String> getPlannerNote(DateTime date) async {
    final rows = await (await database).query(
      'planner_notes',
      columns: ['note'],
      where: 'plan_date = ?',
      whereArgs: [_dateKey(date)],
    );
    return rows.isEmpty ? '' : rows.first['note'] as String;
  }

  Future<void> savePlannerNote(DateTime date, String note) async {
    final db = await database;
    if (note.trim().isEmpty) {
      await db.delete(
        'planner_notes',
        where: 'plan_date = ?',
        whereArgs: [_dateKey(date)],
      );
    } else {
      await db.insert('planner_notes', {
        'plan_date': _dateKey(date),
        'note': note,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> clearMealPlan() async =>
      (await database).delete('calendar_meal_plan');
}
