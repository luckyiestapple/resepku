import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart'
    show databaseFactoryFfiWeb;

import '../../../core/utils/measure_parser.dart';
import '../../../core/utils/recipe_labels.dart';
import '../../models/recipe_model.dart';
import 'recipes_seed_data.dart';

/// Relational SQLite database (`resepku.db`, schema v9) supporting both
/// Flutter Web (`sqflite_common_ffi_web`) and Mobile (Android/iOS) as the
/// single offline source of truth for pre-populated `recipes` plus per-user
/// `users`, `favorites`, `meal_plans`, `planner_notes`, `shopping_list`, and
/// `shopping_contributions`.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const int schemaVersion = 11;

  Database? _database;

  final ValueNotifier<int> favoritesVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> plannerVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> shoppingListVersion = ValueNotifier<int>(0);

  Future<Database> get database async => _database ??= await _openDatabase();

  Future<Database> _openDatabase() async {
    try {
      if (kIsWeb) {
        databaseFactory = databaseFactoryFfiWeb;
      }
      final dbPath = kIsWeb
          ? 'resepku.db'
          : join(await getDatabasesPath(), 'resepku.db');

      return await openDatabase(
        dbPath,
        version: schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createV9Schema,
        onUpgrade: _upgradeSchema,
      );
    } catch (e, st) {
      debugPrint('AppDatabase._openDatabase failed: $e\n$st');
      rethrow;
    }
  }

  Future<void> _createV9Schema(Database db, int version) async {
    try {
      await _createRecipesTable(db);
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_meta (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
      await _createUserScopedTables(db);
      await _seedRecipes(db);
    } catch (e, st) {
      debugPrint('AppDatabase._createV9Schema failed: $e\n$st');
      rethrow;
    }
  }

  Future<void> _createRecipesTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recipes (
        meal_id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        area TEXT NOT NULL,
        region TEXT NOT NULL DEFAULT '',
        island TEXT NOT NULL DEFAULT '',
        meal_type TEXT NOT NULL DEFAULT 'berat',
        thumb TEXT NOT NULL,
        instructions TEXT NOT NULL,
        ingredients_json TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createUserScopedTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE,
        email TEXT UNIQUE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS favorites (
        user_id INTEGER NOT NULL,
        meal_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        PRIMARY KEY (user_id, meal_id),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (meal_id) REFERENCES recipes(meal_id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS meal_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        plan_date TEXT NOT NULL,
        meal_type TEXT NOT NULL,
        meal_id TEXT NOT NULL,
        UNIQUE(user_id, plan_date, meal_type),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (meal_id) REFERENCES recipes(meal_id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS planner_notes (
        user_id INTEGER NOT NULL,
        plan_date TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        PRIMARY KEY (user_id, plan_date),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS shopping_list (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        nama_bahan TEXT NOT NULL,
        normalized_name TEXT NOT NULL,
        jumlah REAL NOT NULL DEFAULT 0,
        satuan TEXT NOT NULL DEFAULT '',
        is_numeric INTEGER NOT NULL DEFAULT 1,
        used_in_recipes TEXT NOT NULL DEFAULT '',
        is_checked INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        UNIQUE(user_id, normalized_name, satuan),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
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

  /// Pre-populates all bundled Indonesian & international recipes into SQLite
  /// using parameterized `Batch.insert` / `Batch.update` calls so special
  /// characters/quotes are safely escaped without firing `ON DELETE CASCADE`.
  Future<void> _seedRecipes(DatabaseExecutor db) async {
    final existingRows = await db.query('recipes', columns: ['meal_id']);
    final existingIds = existingRows
        .map((row) => (row['meal_id'] ?? '').toString())
        .toSet();

    final batch = db.batch();
    for (final raw in allSeedRecipes) {
      final model = RecipeModel.fromMap(raw);
      final data = model.toDbMap(favorite: false);
      if (existingIds.contains(model.id)) {
        data.remove('meal_id');
        data.remove('is_favorite');
        batch.update(
          'recipes',
          data,
          where: 'meal_id = ?',
          whereArgs: [model.id],
        );
      } else {
        batch.insert(
          'recipes',
          data,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
    await batch.commit(noResult: true);
  }

  Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    try {
      if (oldVersion < 5) {
        await _migrateToV5(db);
      }
      if (oldVersion < 6) {
        await _migrateToV6(db);
      }
      if (oldVersion < 7) {
        await _migrateToV7(db);
      }
      if (oldVersion < 8) {
        await _migrateToV8(db);
      }
      if (oldVersion < 9) {
        await _migrateToV9(db);
      }
      if (oldVersion < 10) {
        await _migrateToV10(db);
      }
      if (oldVersion < 11) {
        await _seedRecipes(db);
      }
    } catch (e, st) {
      debugPrint(
        'AppDatabase._upgradeSchema ($oldVersion -> $newVersion) failed: $e\n$st',
      );
      rethrow;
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
          is_numeric INTEGER NOT NULL DEFAULT 1
        )
      ''');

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
    }
  }

  Future<void> _migrateToV7(Database db) async {
    await db.execute('DROP TABLE IF EXISTS shopping_contributions');
    await db.execute('DROP TABLE IF EXISTS shopping_list');
    await db.execute('DROP TABLE IF EXISTS meal_plans');
    await db.execute('DROP TABLE IF EXISTS planner_notes');
    await db.execute('DROP TABLE IF EXISTS favorites');
    await db.delete(
      'app_meta',
      where: 'key = ?',
      whereArgs: ['initial_seed_done'],
    );
    await _createUserScopedTables(db);
  }

  Future<void> _migrateToV8(Database db) async {
    await _createRecipesTable(db);
    final recipeCols = (await db.rawQuery(
      'PRAGMA table_info(recipes)',
    )).map((c) => c['name'] as String).toSet();
    if (!recipeCols.contains('meal_type')) {
      await db.execute(
        "ALTER TABLE recipes ADD COLUMN meal_type TEXT NOT NULL DEFAULT 'berat'",
      );
    }

    final userCols = (await db.rawQuery(
      'PRAGMA table_info(users)',
    )).map((c) => c['name'] as String).toSet();
    if (userCols.contains('email') && !userCols.contains('username')) {
      try {
        await db.execute('ALTER TABLE users RENAME COLUMN email TO username');
      } catch (_) {
        await _rebuildUserScopedTables(db);
      }
    } else if (userCols.isEmpty) {
      await _createUserScopedTables(db);
    }
  }

  /// Ensures schema consistency across all platforms (Web & Mobile), repairs
  /// any conflicting legacy tables, sanitizes instructions, and seeds recipes.
  Future<void> _migrateToV9(Database db) async {
    await _createRecipesTable(db);
    final recipeCols = (await db.rawQuery(
      'PRAGMA table_info(recipes)',
    )).map((c) => c['name'] as String).toSet();
    if (!recipeCols.contains('meal_type')) {
      await db.execute(
        "ALTER TABLE recipes ADD COLUMN meal_type TEXT NOT NULL DEFAULT 'berat'",
      );
    }

    final userCols = (await db.rawQuery(
      'PRAGMA table_info(users)',
    )).map((c) => c['name'] as String).toSet();
    if (!userCols.contains('username')) {
      await _rebuildUserScopedTables(db);
    } else {
      final mealPlanCols = (await db.rawQuery(
        'PRAGMA table_info(meal_plans)',
      )).map((c) => c['name'] as String).toSet();
      final shoppingCols = (await db.rawQuery(
        'PRAGMA table_info(shopping_list)',
      )).map((c) => c['name'] as String).toSet();
      if (!mealPlanCols.contains('user_id') || !shoppingCols.contains('user_id')) {
        await _rebuildUserScopedTables(db);
      } else {
        await _createUserScopedTables(db);
      }
    }

    final existingRecipes = await db.query(
      'recipes',
      columns: ['meal_id', 'instructions'],
    );
    final batch = db.batch();
    for (final row in existingRecipes) {
      final mealId = (row['meal_id'] ?? '').toString();
      if (mealId.isEmpty) continue;
      final cleaned = RecipeModel.sanitizeSteps(row['instructions']);
      batch.update(
        'recipes',
        {'instructions': jsonEncode(cleaned)},
        where: 'meal_id = ?',
        whereArgs: [mealId],
      );
    }
    await batch.commit(noResult: true);

    await _seedRecipes(db);
  }

  Future<void> _migrateToV10(Database db) async {
    final userCols = (await db.rawQuery(
      'PRAGMA table_info(users)',
    )).map((c) => c['name'] as String).toSet();

    if (userCols.isEmpty || !userCols.contains('username')) {
      await _rebuildUserScopedTables(db);
      return;
    }

    if (!userCols.contains('email')) {
      await db.execute('ALTER TABLE users ADD COLUMN email TEXT');
    }
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_users_email ON users(email)',
    );
  }

  Future<void> _rebuildUserScopedTables(DatabaseExecutor db) async {
    await db.execute('DROP TABLE IF EXISTS shopping_contributions');
    await db.execute('DROP TABLE IF EXISTS shopping_list');
    await db.execute('DROP TABLE IF EXISTS meal_plans');
    await db.execute('DROP TABLE IF EXISTS planner_notes');
    await db.execute('DROP TABLE IF EXISTS favorites');
    await db.execute('DROP TABLE IF EXISTS users');
    await _createUserScopedTables(db);
  }
}
