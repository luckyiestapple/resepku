import 'package:flutter/foundation.dart';

import '../../data/datasources/local/app_database.dart';
import '../../data/models/recipe_model.dart';
import '../../data/repositories/recipe_repository.dart';

/// ViewModel synchronizing per-user saved favorite recipes from SQLite.
class FavoritesViewModel extends ChangeNotifier {
  FavoritesViewModel({
    this._userId,
    RecipeRepository? repository,
    AppDatabase? database,
  }) : _repository = repository ?? RecipeRepository(),
       _db = database ?? AppDatabase.instance {
    _db.favoritesVersion.addListener(loadFavorites);
  }

  final RecipeRepository _repository;
  final AppDatabase _db;

  int? _userId;
  List<RecipeModel> _favorites = const [];
  bool _loading = true;

  List<RecipeModel> get favorites => _favorites;
  bool get loading => _loading;

  void setUserId(int? userId) {
    if (_userId == userId) return;
    _userId = userId;
    loadFavorites();
  }

  Future<void> loadFavorites() async {
    final userId = _userId;
    if (userId == null) {
      _favorites = const [];
      _loading = false;
      notifyListeners();
      return;
    }

    _favorites = await _repository.getFavorites(userId: userId);
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _db.favoritesVersion.removeListener(loadFavorites);
    super.dispose();
  }
}
