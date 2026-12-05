import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/utils/measure_parser.dart';
import '../../../core/utils/recipe_labels.dart';

/// Relational SQLite database (`resepku.db`, schema v6) linking `recipes`,
/// `meal_plans`, `shopping_list` (accumulated quantities + `used_in_recipes`),
/// and `shopping_contributions` for exact add/merge/subtract synchronization.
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
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createV6Schema,
      onUpgrade: _upgradeSchema,
    );
  }

  Future<void> _createV6Schema(Database db, int version) async {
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
      CREATE TABLE app_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await _createShoppingTables(db);
  }

  Future<void> _createShoppingTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS shopping_list (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_bahan TEXT NOT NULL,
        normalized_name TEXT NOT NULL,
        jumlah REAL NOT NULL DEFAULT 0,
        satuan TEXT NOT NULL DEFAULT '',
        is_numeric INTEGER NOT NULL DEFAULT 1,
        used_in_recipes TEXT NOT NULL DEFAULT '',
        is_checked INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        UNIQUE(normalized_name, satuan)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS shopping_contributions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        shopping_item_id INTEGER NOT NULL,
        meal_plan_id INTEGER,
        source_label TEXT NOT NULL,
        jumlah REAL NOT NULL,
        is_numeric INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (shopping_item_id) REFERENCES shopping_list(id) ON DELETE CASCADE,
        FOREIGN KEY (meal_plan_id) REFERENCES meal_plans(id) ON DELETE CASCADE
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
    if (oldVersion < 6) {
      await _migrateToV6(db);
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
  }

  Future<void> _migrateToV6(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    final cols = (await db.rawQuery(
      'PRAGMA table_info(shopping_list)',
    )).map((c) => c['name'] as String).toSet();

    if (!cols.contains('nama_bahan')) {
      final oldRows = await db.query('shopping_list');
      await db.execute('DROP TABLE IF EXISTS shopping_list');
      await _createShoppingTables(db);

      final nowIso = DateTime.now().toIso8601String();
      for (final old in oldRows) {
        final name = (old['ingredient'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        final parsed = MeasureParser.parse((old['measure'] ?? '').toString());
        final normName = name.toLowerCase();
        final recipeName = (old['recipe_name'] ?? 'Resep').toString();
        final checked = old['is_checked'] == 1;

        final existing = await db.query(
          'shopping_list',
          where: 'normalized_name = ? AND satuan = ?',
          whereArgs: [normName, parsed.unit],
        );
        int itemId;
        if (existing.isEmpty) {
          itemId = await db.insert('shopping_list', {
            'nama_bahan': name,
            'normalized_name': normName,
            'jumlah': parsed.quantity,
            'satuan': parsed.unit,
            'is_numeric': parsed.isNumeric ? 1 : 0,
            'used_in_recipes': recipeName,
            'is_checked': checked ? 1 : 0,
            'created_at': nowIso,
          });
        } else {
          itemId = existing.first['id'] as int;
        }
        await db.insert('shopping_contributions', {
          'shopping_item_id': itemId,
          'meal_plan_id': null,
          'source_label': recipeName,
          'jumlah': parsed.quantity,
          'is_numeric': parsed.isNumeric ? 1 : 0,
        });
      }
    } else {
      await _createShoppingTables(db);
    }

    // If user already had meal plans from earlier versions, avoid overwriting them
    // unless `meal_plans` is currently empty.
    final existingPlanCount =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM meal_plans'),
        ) ??
        0;
    if (existingPlanCount > 0) {
      await db.insert('app_meta', {
        'key': 'initial_seed_done',
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }
}
