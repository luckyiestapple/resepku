import 'package:flutter/foundation.dart';

import '../../core/utils/recipe_labels.dart';
import '../../data/datasources/local/app_database.dart';
import '../../data/models/meal_plan_model.dart';
import '../../data/models/recipe_model.dart';
import '../../data/repositories/meal_plan_repository.dart';
import '../../data/repositories/recipe_repository.dart';
import '../../data/repositories/shopping_list_repository.dart';

/// ViewModel managing the Monday–Sunday weekly meal planner, initial 10-meal
/// Nusantara seeding, and automatic synchronization with `shopping_list`.
class MealPlannerViewModel extends ChangeNotifier {
  MealPlannerViewModel({
    MealPlanRepository? planRepository,
    RecipeRepository? recipeRepository,
    ShoppingListRepository? shoppingRepository,
    AppDatabase? database,
  }) : _planRepo = planRepository ?? MealPlanRepository(),
       _recipeRepo = recipeRepository ?? RecipeRepository(),
       _shoppingRepo = shoppingRepository ?? ShoppingListRepository(),
       _db = database ?? AppDatabase.instance {
    _db.plannerVersion.addListener(loadWeek);
  }

  static const mealSlots = ['Sarapan', 'Makan Siang', 'Makan Malam'];

  final MealPlanRepository _planRepo;
  final RecipeRepository _recipeRepo;
  final ShoppingListRepository _shoppingRepo;
  final AppDatabase _db;

  DateTime _selectedDay = dateOnly(DateTime.now());
  Map<String, List<MealPlanModel>> _weekPlans = {};
  String _currentNote = '';
  bool _loading = true;
  bool _generatingShopping = false;
  String? _error;

  DateTime get selectedDay => _selectedDay;
  DateTime get weekStart => mondayOfWeek(_selectedDay);
  Map<String, List<MealPlanModel>> get weekPlans => _weekPlans;
  String get currentNote => _currentNote;
  bool get loading => _loading;
  bool get generatingShopping => _generatingShopping;
  String? get error => _error;

  List<MealPlanModel> get selectedDayPlans =>
      _weekPlans[dateKey(_selectedDay)] ?? const [];

  List<MealPlanModel> get allWeekPlans =>
      _weekPlans.values.expand((list) => list).toList();

  int get weekMealCount => allWeekPlans.length;

  MealPlanModel? planForSlot(String mealType) {
    for (final item in selectedDayPlans) {
      if (item.mealType == mealType) return item;
    }
    return null;
  }

  Future<void> loadWeek() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      await _planRepo.seedInitialPlansIfNeeded();
      final start = weekStart;
      final end = start.add(const Duration(days: 6));
      _weekPlans = await _planRepo.getMealPlansInRange(start, end);
      _currentNote = await _planRepo.getPlannerNote(_selectedDay);
    } catch (_) {
      _error = 'Data jadwal makan gagal dibuka. Coba muat ulang halaman.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> selectDay(DateTime day) async {
    final normalized = dateOnly(day);
    final weekChanged = mondayOfWeek(normalized) != weekStart;
    _selectedDay = normalized;
    if (weekChanged) {
      await loadWeek();
      return;
    }
    _currentNote = await _planRepo.getPlannerNote(normalized);
    notifyListeners();
  }

  Future<void> assignMeal(String mealType, RecipeModel recipe) =>
      _planRepo.saveMealPlan(_selectedDay, mealType, recipe);

  Future<void> removeMeal(String mealType) =>
      _planRepo.removeMealPlan(_selectedDay, mealType);

  Future<void> updateNote(String note) {
    _currentNote = note;
    return _planRepo.savePlannerNote(_selectedDay, note);
  }

  Future<List<RecipeModel>> loadPickerRecipes({String query = ''}) =>
      _recipeRepo.browseRecipes(query: query);

  Future<List<RecipeModel>> loadFavoriteRecipes() =>
      _recipeRepo.getFavorites();

  Future<int> syncWeekToShoppingList() =>
      _shoppingRepo.generateFromMealPlans(allWeekPlans);

  Future<int> generateShoppingList({required bool weekly}) async {
    _generatingShopping = true;
    notifyListeners();
    try {
      return await _shoppingRepo.generateFromMealPlans(
        weekly ? allWeekPlans : selectedDayPlans,
      );
    } finally {
      _generatingShopping = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _db.plannerVersion.removeListener(loadWeek);
    super.dispose();
  }
}
