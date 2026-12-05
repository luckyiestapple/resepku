import 'package:flutter/foundation.dart';

import '../../data/datasources/local/app_database.dart';
import '../../data/models/recipe_model.dart';
import '../../data/repositories/recipe_repository.dart';

/// ViewModel synchronizing saved favorite recipes from the `recipes` SQLite table.
class FavoritesViewModel extends ChangeNotifier {
  FavoritesViewModel({
    RecipeRepository? repository,
    AppDatabase? database,
  }) : _repository = repository ?? RecipeRepository(),
       _db = database ?? AppDatabase.instance {
    _db.favoritesVersion.addListener(loadFavorites);
  }

  final RecipeRepository _repository;
  final AppDatabase _db;

  List<RecipeModel> _favorites = const [];
  bool _loading = true;

  List<RecipeModel> get favorites => _favorites;
  bool get loading => _loading;

  Future<void> loadFavorites() async {
    _favorites = await _repository.getFavorites();
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _db.favoritesVersion.removeListener(loadFavorites);
    super.dispose();
  }
}
