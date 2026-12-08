import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/recipe_model.dart';
import '../../data/repositories/recipe_repository.dart';

/// ViewModel managing offline SQLite recipe search, country/island/category
/// filters (including Dessert), and loading state.
class RecipeSearchViewModel extends ChangeNotifier {
  RecipeSearchViewModel({RecipeRepository? repository})
    : _repository = repository ?? RecipeRepository();

  final RecipeRepository _repository;
  Timer? _debounce;

  List<RecipeModel> _recipes = const [];
  List<Map<String, String>> _areas = const [
    {'area': 'semua', 'country': 'Semua negara (Indonesia & Dunia)'},
    {'area': 'Indonesian', 'country': 'Indonesia (Sabang – Merauke)'},
  ];
  String _query = '';
  String _selectedArea = 'semua';
  String _selectedIsland = 'semua';
  String _mealType = 'semua';
  bool _loading = false;
  String? _error;

  List<RecipeModel> get recipes => _recipes;
  List<Map<String, String>> get areas => _areas;
  String get query => _query;
  String get selectedArea => _selectedArea;
  String get selectedIsland => _selectedIsland;
  String get mealType => _mealType;
  bool get loading => _loading;
  String? get error => _error;

  bool get showIslandFilters =>
      _selectedArea == 'semua' || _selectedArea == 'Indonesian';

  Future<void> initialize() async {
    await Future.wait([loadAreas(), search('')]);
  }

  Future<void> loadAreas() async {
    try {
      final results = await _repository.getAreas();
      _areas = [
        {'area': 'semua', 'country': 'Semua negara (Indonesia & Dunia)'},
        {'area': 'Indonesian', 'country': 'Indonesia (Sabang – Merauke)'},
        ...results.where((item) => item['area'] != 'Indonesian'),
      ];
      notifyListeners();
    } catch (e, st) {
      debugPrint('RecipeSearchViewModel.loadAreas failed: $e\n$st');
    }
  }

  void onQueryChanged(String value) {
    _query = value;
    notifyListeners();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      search(value);
    });
  }

  void selectArea(String area) {
    _selectedArea = area;
    if (area != 'semua' && area != 'Indonesian') {
      _selectedIsland = 'semua';
    }
    search(_query);
  }

  void selectIsland(String island) {
    _selectedIsland = island;
    search(_query);
  }

  void selectMealType(String type) {
    _mealType = type;
    search(_query);
  }

  Future<void> search(String query) async {
    _query = query;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _recipes = await _repository.browseRecipes(
        query: query,
        area: _selectedArea == 'semua' ? null : _selectedArea,
        island: showIslandFilters ? _selectedIsland : null,
        mealType: _mealType,
      );
    } catch (e, st) {
      debugPrint('RecipeSearchViewModel.search failed: $e\n$st');
      _error = 'Gagal memuat resep dari database SQLite lokal ($e).';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
