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

/// Domain/data model representing a recipe from either TheMealDB API,
/// bundled Indonesian recipes, or the local SQLite `recipes` table.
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

  List<String> get cookingSteps => instructions
      .split(RegExp(r'\r?\n'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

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

    return RecipeModel(
      id: (map['id'] ?? map['meal_id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      category: (map['category'] ?? '-').toString(),
      area: (map['area'] ?? '-').toString(),
      region: (map['region'] ?? '').toString(),
      island: (map['island'] ?? '').toString(),
      mealType: (map['mealType'] ?? '').toString(),
      thumb: (map['thumb'] ?? '').toString(),
      instructions: (map['instructions'] ?? '').toString(),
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
    'thumb': thumb,
    'instructions': instructions,
    'ingredients_json': jsonEncode(
      ingredients.map((item) => item.toMap()).toList(),
    ),
    'is_favorite': favorite ? 1 : 0,
    'updated_at': DateTime.now().toIso8601String(),
  };
}
