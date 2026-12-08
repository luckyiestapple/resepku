import 'package:flutter/foundation.dart';

import '../../data/models/recipe_model.dart';
import '../../data/repositories/meal_plan_repository.dart';
import '../../data/repositories/recipe_repository.dart';

/// ViewModel handling recipe detail loading, per-user favorite toggling,
/// and meal scheduling (which automatically syncs ingredients to shopping list).
class RecipeDetailViewModel extends ChangeNotifier {
  RecipeDetailViewModel({
    required RecipeModel initialRecipe,
    this._userId,
    RecipeRepository? recipeRepository,
    MealPlanRepository? mealPlanRepository,
  }) : _recipe = initialRecipe,
       _recipeRepo = recipeRepository ?? RecipeRepository(),
       _planRepo = mealPlanRepository ?? MealPlanRepository();

  final RecipeRepository _recipeRepo;
  final MealPlanRepository _planRepo;

  int? _userId;
  RecipeModel _recipe;
  bool _isFavorite = false;
  bool _loadingDetails = false;

  RecipeModel get recipe => _recipe;
  bool get isFavorite => _isFavorite;
  bool get loadingDetails => _loadingDetails;

  void setUserId(int? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _loadFavoriteStatus();
  }

  Future<void> initialize() async {
    await Future.wait([
      _loadFavoriteStatus(),
      if (_recipe.ingredients.isEmpty) _fetchDetails(),
    ]);
  }

  Future<void> _loadFavoriteStatus() async {
    final userId = _userId;
    if (userId == null) {
      _isFavorite = false;
      notifyListeners();
      return;
    }
    _isFavorite = await _recipeRepo.isFavorite(_recipe.id, userId: userId);
    notifyListeners();
  }

  Future<void> _fetchDetails() async {
    _loadingDetails = true;
    notifyListeners();
    try {
      _recipe = await _recipeRepo.getRecipeDetails(_recipe.id);
    } catch (e, st) {
      debugPrint('RecipeDetailViewModel._fetchDetails failed: $e\n$st');
    } finally {
      _loadingDetails = false;
      notifyListeners();
    }
  }

  Future<bool> toggleFavorite() async {
    final userId = _userId;
    if (userId == null) return false;
    if (_recipe.ingredients.isEmpty) {
      await _fetchDetails();
    }
    _isFavorite = await _recipeRepo.toggleFavorite(_recipe, userId: userId);
    notifyListeners();
    return _isFavorite;
  }

  Future<void> scheduleToMealPlan(DateTime date, String mealType) async {
    final userId = _userId;
    if (userId == null) {
      throw StateError('Pengguna belum masuk akun.');
    }
    try {
      if (_recipe.ingredients.isEmpty) {
        await _fetchDetails();
      }
      await _planRepo.saveMealPlan(date, mealType, _recipe, userId: userId);
    } catch (e, st) {
      debugPrint('RecipeDetailViewModel.scheduleToMealPlan failed: $e\n$st');
      rethrow;
    }
  }
}
