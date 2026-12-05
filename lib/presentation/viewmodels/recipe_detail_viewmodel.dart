import 'package:flutter/foundation.dart';

import '../../data/models/recipe_model.dart';
import '../../data/repositories/meal_plan_repository.dart';
import '../../data/repositories/recipe_repository.dart';
import '../../data/repositories/shopping_list_repository.dart';

/// ViewModel handling recipe detail loading, favorite toggling, meal scheduling,
/// and adding ingredients to the SQLite shopping list.
class RecipeDetailViewModel extends ChangeNotifier {
  RecipeDetailViewModel({
    required RecipeModel initialRecipe,
    RecipeRepository? recipeRepository,
    MealPlanRepository? mealPlanRepository,
    ShoppingListRepository? shoppingRepository,
  }) : _recipe = initialRecipe,
       _recipeRepo = recipeRepository ?? RecipeRepository(),
       _planRepo = mealPlanRepository ?? MealPlanRepository(),
       _shoppingRepo = shoppingRepository ?? ShoppingListRepository();

  final RecipeRepository _recipeRepo;
  final MealPlanRepository _planRepo;
  final ShoppingListRepository _shoppingRepo;

  RecipeModel _recipe;
  bool _isFavorite = false;
  bool _loadingDetails = false;

  RecipeModel get recipe => _recipe;
  bool get isFavorite => _isFavorite;
  bool get loadingDetails => _loadingDetails;

  Future<void> initialize() async {
    await Future.wait([
      _loadFavoriteStatus(),
      if (_recipe.ingredients.isEmpty && !_recipe.isLocal) _fetchDetails(),
    ]);
  }

  Future<void> _loadFavoriteStatus() async {
    _isFavorite = await _recipeRepo.isFavorite(_recipe.id);
    notifyListeners();
  }

  Future<void> _fetchDetails() async {
    _loadingDetails = true;
    notifyListeners();
    try {
      _recipe = await _recipeRepo.getRecipeDetails(_recipe.id);
    } catch (_) {
      // Summary data remains visible if network lookup fails.
    } finally {
      _loadingDetails = false;
      notifyListeners();
    }
  }

  Future<bool> toggleFavorite() async {
    if (_recipe.ingredients.isEmpty && !_recipe.isLocal) {
      await _fetchDetails();
    }
    _isFavorite = await _recipeRepo.toggleFavorite(_recipe);
    notifyListeners();
    return _isFavorite;
  }

  Future<int> addToShoppingList() async {
    if (_recipe.ingredients.isEmpty && !_recipe.isLocal) {
      await _fetchDetails();
    }
    return _shoppingRepo.insertIngredientsFromRecipe(_recipe);
  }

  Future<void> scheduleToMealPlan(DateTime date, String mealType) async {
    if (_recipe.ingredients.isEmpty && !_recipe.isLocal) {
      await _fetchDetails();
    }
    await _planRepo.saveMealPlan(date, mealType, _recipe);
  }
}
