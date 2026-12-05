import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/utils/recipe_labels.dart';

/// Relational SQLite database (`resepku.db`, schema v5) with foreign-key
/// constraints linking `recipes`, `meal_plans`, and `shopping_list`.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  final ValueNotifier<int> favoritesVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> plannerVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> shoppingListVersion = ValueNotifier<int>(0);

  Future<Database> get database async => _database ??= await _openDatabase();

  Future<Database> _openDatabase() async {
    final dbPath = join(await getDatabasesPath(), 'resepku.db');
    return openDatabase(
      dbPath,
      version: 5,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createV5Schema,
      onUpgrade: _upgradeSchema,
    );
  }

  Future<void> _createV5Schema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE recipes (
        meal_id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        area TEXT NOT NULL,
        region TEXT NOT NULL DEFAULT '',
        island TEXT NOT NULL DEFAULT '',
        thumb TEXT NOT NULL,
        instructions TEXT NOT NULL,
        ingredients_json TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE meal_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_date TEXT NOT NULL,
        meal_type TEXT NOT NULL,
        meal_id TEXT NOT NULL,
        UNIQUE(plan_date, meal_type),
        FOREIGN KEY (meal_id) REFERENCES recipes(meal_id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE planner_notes (
        plan_date TEXT PRIMARY KEY,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE shopping_list (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ingredient TEXT NOT NULL,
        measure TEXT NOT NULL,
        recipe_name TEXT NOT NULL,
        meal_id TEXT,
        meal_plan_id INTEGER,
        is_checked INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (meal_id) REFERENCES recipes(meal_id) ON DELETE SET NULL,
        FOREIGN KEY (meal_plan_id) REFERENCES meal_plans(id) ON DELETE SET NULL
      )
    ''');
  }

  Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 5) {
      await _migrateToV5(db);
    }
  }

  Future<void> _migrateToV5(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recipes (
        meal_id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        area TEXT NOT NULL,
        region TEXT NOT NULL DEFAULT '',
        island TEXT NOT NULL DEFAULT '',
        thumb TEXT NOT NULL,
        instructions TEXT NOT NULL,
        ingredients_json TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS meal_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_date TEXT NOT NULL,
        meal_type TEXT NOT NULL,
        meal_id TEXT NOT NULL,
        UNIQUE(plan_date, meal_type),
        FOREIGN KEY (meal_id) REFERENCES recipes(meal_id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS planner_notes (
        plan_date TEXT PRIMARY KEY,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');

    final tables = (await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'",
    )).map((row) => row['name'] as String).toSet();

    final nowIso = DateTime.now().toIso8601String();

    if (tables.contains('favorites')) {
      final oldFavs = await db.query('favorites');
      for (final row in oldFavs) {
        await db.insert('recipes', {
          'meal_id': row['meal_id'],
          'name': row['name'],
          'category': row['category'],
          'area': row['area'],
          'region': '',
          'island': '',
          'thumb': row['thumb'],
          'instructions': row['instructions'],
          'ingredients_json': row['ingredients_json'],
          'is_favorite': 1,
          'updated_at': nowIso,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }

    if (tables.contains('calendar_meal_plan')) {
      final oldPlans = await db.query('calendar_meal_plan');
      for (final row in oldPlans) {
        final mealId = row['meal_id'].toString();
        final recipeMap = Map<String, dynamic>.from(
          jsonDecode(row['recipe_json'] as String) as Map,
        );
        final existing = await db.query(
          'recipes',
          columns: ['is_favorite'],
          where: 'meal_id = ?',
          whereArgs: [mealId],
        );
        final wasFavorite =
            existing.isNotEmpty && existing.first['is_favorite'] == 1;

        await db.insert('recipes', {
          'meal_id': mealId,
          'name': (recipeMap['name'] ?? row['name'] ?? '').toString(),
          'category': (recipeMap['category'] ?? '-').toString(),
          'area': (recipeMap['area'] ?? '-').toString(),
          'region': (recipeMap['region'] ?? '').toString(),
          'island': (recipeMap['island'] ?? '').toString(),
          'thumb': (recipeMap['thumb'] ?? row['thumb'] ?? '').toString(),
          'instructions': (recipeMap['instructions'] ?? '').toString(),
          'ingredients_json': jsonEncode(recipeMap['ingredients'] ?? []),
          'is_favorite': wasFavorite ? 1 : 0,
          'updated_at': nowIso,
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        await db.insert('meal_plans', {
          'plan_date': row['plan_date'],
          'meal_type': row['meal_type'],
          'meal_id': mealId,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    } else if (tables.contains('meal_plan')) {
      final oldPlans = await db.query('meal_plan');
      final monday = mondayOfWeek(DateTime.now());
      for (final row in oldPlans) {
        final mealId = row['meal_id'].toString();
        final recipeMap = Map<String, dynamic>.from(
          jsonDecode(row['recipe_json'] as String) as Map,
        );
        await db.insert('recipes', {
          'meal_id': mealId,
          'name': (recipeMap['name'] ?? row['name'] ?? '').toString(),
          'category': (recipeMap['category'] ?? '-').toString(),
          'area': (recipeMap['area'] ?? '-').toString(),
          'region': (recipeMap['region'] ?? '').toString(),
          'island': (recipeMap['island'] ?? '').toString(),
          'thumb': (recipeMap['thumb'] ?? row['thumb'] ?? '').toString(),
          'instructions': (recipeMap['instructions'] ?? '').toString(),
          'ingredients_json': jsonEncode(recipeMap['ingredients'] ?? []),
          'is_favorite': 0,
          'updated_at': nowIso,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);

        final date = monday.add(Duration(days: row['day_index'] as int));
        await db.insert('meal_plans', {
          'plan_date': dateKey(date),
          'meal_type': row['meal_type'],
          'meal_id': mealId,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    if (tables.contains('shopping_list')) {
      final cols = (await db.rawQuery(
        'PRAGMA table_info(shopping_list)',
      )).map((c) => c['name'] as String).toSet();
      if (!cols.contains('meal_id')) {
        await db.execute('ALTER TABLE shopping_list ADD COLUMN meal_id TEXT');
      }
      if (!cols.contains('meal_plan_id')) {
        await db.execute(
          'ALTER TABLE shopping_list ADD COLUMN meal_plan_id INTEGER',
        );
      }
      if (!cols.contains('created_at')) {
        await db.execute(
          "ALTER TABLE shopping_list ADD COLUMN created_at TEXT NOT NULL DEFAULT ''",
        );
      }
    }
  }
}
