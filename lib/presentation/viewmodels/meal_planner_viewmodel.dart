import 'package:flutter/foundation.dart';

import '../../core/utils/recipe_labels.dart';
import '../../data/datasources/local/app_database.dart';
import '../../data/models/meal_plan_model.dart';
import '../../data/models/recipe_model.dart';
import '../../data/repositories/meal_plan_repository.dart';
import '../../data/repositories/recipe_repository.dart';

/// ViewModel managing the per-user Monday–Sunday weekly meal planner and
/// automatic synchronization with `shopping_list`.
class MealPlannerViewModel extends ChangeNotifier {
  MealPlannerViewModel({
    this._userId,
    MealPlanRepository? planRepository,
    RecipeRepository? recipeRepository,
    AppDatabase? database,
  }) : _planRepo = planRepository ?? MealPlanRepository(),
       _recipeRepo = recipeRepository ?? RecipeRepository(),
       _db = database ?? AppDatabase.instance {
    _db.plannerVersion.addListener(loadMealPlans);
  }

  static const mealSlots = ['Sarapan', 'Makan Siang', 'Makan Malam'];

  final MealPlanRepository _planRepo;
  final RecipeRepository _recipeRepo;
  final AppDatabase _db;

  int? _userId;
  DateTime _selectedDay = dateOnly(DateTime.now());
  Map<String, List<MealPlanModel>> _weekPlans = {};
  String _currentNote = '';
  bool _loading = true;
  String? _error;

  DateTime get selectedDay => _selectedDay;
  DateTime get weekStart => mondayOfWeek(_selectedDay);
  Map<String, List<MealPlanModel>> get weekPlans => _weekPlans;
  String get currentNote => _currentNote;
  bool get loading => _loading;
  String? get error => _error;

  List<MealPlanModel> get selectedDayPlans =>
      _weekPlans[dateKey(_selectedDay)] ?? const [];

  List<MealPlanModel> get allWeekPlans =>
      _weekPlans.values.expand((list) => list).toList();

  int get weekMealCount => allWeekPlans.length;

  void setUserId(int? userId) {
    if (_userId == userId) return;
    _userId = userId;
    loadMealPlans();
  }

  MealPlanModel? planForSlot(String mealType) {
    for (final item in selectedDayPlans) {
      if (item.mealType == mealType) return item;
    }
    return null;
  }

  Future<void> loadMealPlans() => loadWeek();

  Future<void> loadWeek() async {
    final userId = _userId;
    if (userId == null) {
      _weekPlans = {};
      _currentNote = '';
      _loading = false;
      _error = null;
      notifyListeners();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final start = weekStart;
      final end = start.add(const Duration(days: 6));
      _weekPlans = await _planRepo.getMealPlansInRange(
        start,
        end,
        userId: userId,
      );
      _currentNote = await _planRepo.getPlannerNote(
        _selectedDay,
        userId: userId,
      );
    } catch (e, st) {
      debugPrint('MealPlannerViewModel.loadWeek failed: $e\n$st');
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
      await loadMealPlans();
      return;
    }
    final userId = _userId;
    _currentNote = userId == null
        ? ''
        : await _planRepo.getPlannerNote(normalized, userId: userId);
    notifyListeners();
  }

  Future<void> assignMeal(String mealType, RecipeModel recipe) async {
    final userId = _userId;
    if (userId == null) return;
    try {
      await _planRepo.saveMealPlan(
        _selectedDay,
        mealType,
        recipe,
        userId: userId,
      );
      await loadMealPlans();
    } catch (e, st) {
      debugPrint('MealPlannerViewModel.assignMeal failed: $e\n$st');
      rethrow;
    }
  }

  Future<void> removeMeal(String mealType) async {
    final userId = _userId;
    if (userId == null) return;
    try {
      await _planRepo.removeMealPlan(_selectedDay, mealType, userId: userId);
      await loadMealPlans();
    } catch (e, st) {
      debugPrint('MealPlannerViewModel.removeMeal failed: $e\n$st');
      rethrow;
    }
  }

  Future<void> updateNote(String note) async {
    final userId = _userId;
    _currentNote = note;
    if (userId == null) return;
    await _planRepo.savePlannerNote(_selectedDay, note, userId: userId);
  }

  Future<List<RecipeModel>> loadPickerRecipes({String query = ''}) =>
      _recipeRepo.browseRecipes(query: query);

  Future<List<RecipeModel>> loadFavoriteRecipes() async {
    final userId = _userId;
    if (userId == null) return const [];
    return _recipeRepo.getFavorites(userId: userId);
  }

  @override
  void dispose() {
    _db.plannerVersion.removeListener(loadMealPlans);
    super.dispose();
  }
}
