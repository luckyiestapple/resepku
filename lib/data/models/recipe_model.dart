import 'dart:convert';

/// Represents a single ingredient and measurement pair in a recipe.
class IngredientItem {
  const IngredientItem({required this.ingredient, required this.measure});

  final String ingredient;
  final String measure;

  factory IngredientItem.fromMap(Map<String, dynamic> map) => IngredientItem(
    ingredient: (map['ingredient'] ?? '').toString().trim(),
    measure: (map['measure'] ?? '').toString().trim(),
  );

  Map<String, dynamic> toMap() => {
    'ingredient': ingredient,
    'measure': measure,
  };
}

/// Domain/data model representing a recipe stored in the local SQLite `recipes` table.
class RecipeModel {
  const RecipeModel({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
    this.region = '',
    this.island = '',
    this.mealType = '',
    required this.thumb,
    required this.instructions,
    required this.ingredients,
    this.isFavorite = false,
  });

  final String id;
  final String name;
  final String category;
  final String area;
  final String region;
  final String island;
  final String mealType;
  final String thumb;
  final String instructions;
  final List<IngredientItem> ingredients;
  final bool isFavorite;

  bool get isLocal => id.startsWith('lokal_');

  static final RegExp _standaloneStepLabelRegex = RegExp(
    r'^(?:(?:step|langkah|tahap)\s*\d+\s*[:.\-\)]*|\d+\s*[.\)\-:]+)$',
    caseSensitive: false,
  );

  static final RegExp _leadingStepPrefixRegex = RegExp(
    r'^(?:(?:step|langkah|tahap)\s*\d+\s*[:.\-\)]+|\d+\s*[.\)\-])\s+',
    caseSensitive: false,
  );

  /// Extracts a clean list of cooking steps from either a [List], a JSON-encoded
  /// array string, or newline-delimited instructions, stripping labels like
  /// `"step 1"`, `"langkah 2"`, or `"1."`.
  static List<String> sanitizeSteps(dynamic rawInstructions) {
    final rawLines = <String>[];

    if (rawInstructions is List) {
      for (final item in rawInstructions) {
        final text = item.toString().trim();
        if (text.isNotEmpty) rawLines.addAll(text.split(RegExp(r'\r?\n')));
      }
    } else if (rawInstructions != null) {
      final rawString = rawInstructions.toString().trim();
      if (rawString.startsWith('[') && rawString.endsWith(']')) {
        try {
          final decoded = jsonDecode(rawString);
          if (decoded is List) {
            return sanitizeSteps(decoded);
          }
        } catch (_) {
          // Fallback to newline splitting when string is not valid JSON.
        }
      }
      if (rawString.isNotEmpty) {
        rawLines.addAll(rawString.split(RegExp(r'\r?\n')));
      }
    }

    final cleaned = <String>[];
    for (final line in rawLines) {
      var trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      if (_standaloneStepLabelRegex.hasMatch(trimmed)) continue;
      trimmed = trimmed.replaceFirst(_leadingStepPrefixRegex, '').trim();
      if (trimmed.isEmpty || _standaloneStepLabelRegex.hasMatch(trimmed)) {
        continue;
      }
      cleaned.add(trimmed);
    }
    return cleaned;
  }

  List<String> get cookingSteps => sanitizeSteps(instructions);

  RecipeModel copyWith({
    String? id,
    String? name,
    String? category,
    String? area,
    String? region,
    String? island,
    String? mealType,
    String? thumb,
    String? instructions,
    List<IngredientItem>? ingredients,
    bool? isFavorite,
  }) {
    return RecipeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      area: area ?? this.area,
      region: region ?? this.region,
      island: island ?? this.island,
      mealType: mealType ?? this.mealType,
      thumb: thumb ?? this.thumb,
      instructions: instructions ?? this.instructions,
      ingredients: ingredients ?? this.ingredients,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  factory RecipeModel.fromMap(Map<String, dynamic> map) {
    final rawIngredients = map['ingredients'];
    final parsedIngredients = <IngredientItem>[];
    if (rawIngredients is List) {
      for (final item in rawIngredients) {
        if (item is IngredientItem) {
          parsedIngredients.add(item);
        } else if (item is Map) {
          parsedIngredients.add(
            IngredientItem.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
    } else if (map['ingredients_json'] is String) {
      final decoded = jsonDecode(map['ingredients_json'] as String) as List;
      for (final item in decoded) {
        parsedIngredients.add(
          IngredientItem.fromMap(Map<String, dynamic>.from(item as Map)),
        );
      }
    }

    final rawInstructions = map['instructions'];
    final cleanedSteps = sanitizeSteps(rawInstructions);
    final normalizedInstructions = cleanedSteps.isEmpty
        ? ''
        : jsonEncode(cleanedSteps);

    return RecipeModel(
      id: (map['id'] ?? map['meal_id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      category: (map['category'] ?? '-').toString(),
      area: (map['area'] ?? '-').toString(),
      region: (map['region'] ?? '').toString(),
      island: (map['island'] ?? '').toString(),
      mealType:
          (map['recipe_meal_type'] ?? map['mealType'] ?? map['meal_type'] ?? '')
              .toString(),
      thumb: (map['thumb'] ?? '').toString(),
      instructions: normalizedInstructions,
      ingredients: parsedIngredients,
      isFavorite: map['is_favorite'] == 1 || map['isFavorite'] == true,
    );
  }

  Map<String, dynamic> toDbMap({required bool favorite}) => {
    'meal_id': id,
    'name': name,
    'category': category,
    'area': area,
    'region': region,
    'island': island,
    'meal_type': mealType,
    'thumb': thumb,
    'instructions': jsonEncode(cookingSteps),
    'ingredients_json': jsonEncode(
      ingredients.map((item) => item.toMap()).toList(),
    ),
    'is_favorite': favorite ? 1 : 0,
    'updated_at': DateTime.now().toIso8601String(),
  };
}
