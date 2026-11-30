import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/indonesian_recipes.dart';

class MealApiService {
  static const _baseUrl = 'https://www.themealdb.com/api/json/v1/1';

  static Future<List<Map<String, String>>> getAreas() async {
    final json = await _getJson('list.php', {'a': 'list'});
    final meals = json['meals'] as List<dynamic>? ?? [];
    final areas = <Map<String, String>>[];
    for (final value in meals) {
      final item = value as Map<String, dynamic>;
      final area = item['strArea']?.toString() ?? '';
      final country = item['strCountry']?.toString() ?? area;
      if (area.isNotEmpty && !areas.any((option) => option['area'] == area)) {
        areas.add({'area': area, 'country': country});
      }
    }
    areas.sort((a, b) => a['country']!.compareTo(b['country']!));
    return areas;
  }

  static Future<List<Map<String, dynamic>>> searchMeals(String query) =>
      browseMeals(query: query);

  static Future<List<Map<String, dynamic>>> browseMeals({
    String query = '',
    String? area,
    String mealType = 'semua',
  }) async {
    final cleanQuery = query.trim().toLowerCase();
    final local = indonesianRecipes
        .where((recipe) {
          final matchesQuery =
              cleanQuery.isEmpty ||
              (recipe['name'] as String).toLowerCase().contains(cleanQuery);
          final matchesArea = area == null || area == 'Indonesian';
          final matchesType =
              mealType == 'semua' || recipe['mealType'] == mealType;
          return matchesQuery && matchesArea && matchesType;
        })
        .map((recipe) => Map<String, dynamic>.from(recipe))
        .toList();

    Map<String, dynamic> response = {'meals': <dynamic>[]};
    try {
      if (area != null) {
        response = await _getJson('filter.php', {'a': area});
      } else if (cleanQuery.isNotEmpty) {
        response = await _getJson('search.php', {'s': query.trim()});
      }
    } catch (_) {
      return local;
    }

    final apiMeals = (response['meals'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    var recipes = apiMeals
        .map(
          (meal) => area == null ? _parseMeal(meal) : _summaryMeal(meal, area),
        )
        .where((recipe) {
          final matchesQuery =
              cleanQuery.isEmpty ||
              (recipe['name'] as String).toLowerCase().contains(cleanQuery);
          return matchesQuery;
        })
        .toList();

    // The API's area filter returns summaries; details are needed to filter
    // accurately by course type and to show ingredients in the result cards.
    if (mealType != 'semua' && area != null) {
      recipes = await Future.wait(
        recipes.take(20).map((recipe) async {
          try {
            return await getMealDetails(recipe['id'].toString());
          } catch (_) {
            return recipe;
          }
        }),
      );
    }
    recipes = recipes.where((recipe) {
      final matchesArea = area == null || recipe['area'] == area;
      final matchesType =
          mealType == 'semua' ||
          _typeForCategory(recipe['category']?.toString() ?? '') == mealType;
      return matchesArea && matchesType;
    }).toList();

    final existingNames = local
        .map((r) => (r['name'] as String).toLowerCase())
        .toSet();
    local.addAll(
      recipes.where(
        (r) => !existingNames.contains((r['name'] as String).toLowerCase()),
      ),
    );
    return local;
  }

  static Future<Map<String, dynamic>> getMealDetails(String mealId) async {
    if (mealId.startsWith('lokal_')) {
      return Map<String, dynamic>.from(
        indonesianRecipes.firstWhere((recipe) => recipe['id'] == mealId),
      );
    }
    final json = await _getJson('lookup.php', {'i': mealId});
    final meals = json['meals'] as List<dynamic>? ?? [];
    if (meals.isEmpty) throw Exception('Detail resep tidak ditemukan.');
    return _parseMeal(meals.first as Map<String, dynamic>);
  }

  static Future<Map<String, dynamic>> _getJson(
    String endpoint,
    Map<String, String> params,
  ) async {
    final uri = Uri.parse('$_baseUrl/$endpoint')
        .replace(queryParameters: params);
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Server resep merespons ${response.statusCode}.');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  static Map<String, dynamic> _summaryMeal(
    Map<String, dynamic> meal,
    String area,
  ) => {
    'id': meal['idMeal']?.toString() ?? '',
    'name': meal['strMeal']?.toString() ?? 'Resep tanpa nama',
    'category': meal['strCategory']?.toString() ?? '',
    'area': meal['strArea']?.toString() ?? area,
    'thumb': meal['strMealThumb']?.toString() ?? '',
    'instructions': '',
    'ingredients': <Map<String, String>>[],
  };

  static Map<String, dynamic> _parseMeal(Map<String, dynamic> meal) {
    final ingredients = <Map<String, String>>[];
    for (var i = 1; i <= 20; i++) {
      final ingredient = meal['strIngredient$i']?.toString().trim() ?? '';
      final measure = meal['strMeasure$i']?.toString().trim() ?? '';
      if (ingredient.isNotEmpty && ingredient.toLowerCase() != 'null') {
        ingredients.add({'ingredient': ingredient, 'measure': measure});
      }
    }
    return {
      'id': meal['idMeal']?.toString() ?? '',
      'name': meal['strMeal']?.toString() ?? 'Resep tanpa nama',
      'category': meal['strCategory']?.toString() ?? '-',
      'area': meal['strArea']?.toString() ?? '-',
      'thumb': meal['strMealThumb']?.toString() ?? '',
      'instructions': meal['strInstructions']?.toString() ?? '',
      'ingredients': ingredients,
    };
  }

  static String _typeForCategory(String category) {
    const light = {'starter', 'side', 'dessert', 'miscellaneous', 'breakfast'};
    const heavy = {
      'beef',
      'chicken',
      'goat',
      'lamb',
      'pasta',
      'pork',
      'seafood',
      'vegan',
      'vegetarian',
    };
    final normalized = category.toLowerCase();
    if (light.contains(normalized)) return 'ringan';
    if (heavy.contains(normalized)) return 'berat';
    return 'tidak diketahui';
  }
}
