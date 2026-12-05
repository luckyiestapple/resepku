import 'package:flutter/foundation.dart';

import '../../data/datasources/local/app_database.dart';
import '../../data/models/shopping_item_model.dart';
import '../../data/repositories/meal_plan_repository.dart';
import '../../data/repositories/shopping_list_repository.dart';

/// ViewModel managing the auto-merged SQLite `shopping_list`, manual entries,
/// checkbox toggles, and purchased-item cleanup.
class ShoppingListViewModel extends ChangeNotifier {
  ShoppingListViewModel({
    ShoppingListRepository? repository,
    MealPlanRepository? planRepository,
    AppDatabase? database,
  }) : _repository = repository ?? ShoppingListRepository(),
       _planRepo = planRepository ?? MealPlanRepository(),
       _db = database ?? AppDatabase.instance {
    _db.shoppingListVersion.addListener(loadItems);
  }

  final ShoppingListRepository _repository;
  final MealPlanRepository _planRepo;
  final AppDatabase _db;

  List<ShoppingItemModel> _items = const [];
  bool _loading = true;

  List<ShoppingItemModel> get items => _items;
  bool get loading => _loading;

  int get totalCount => _items.length;
  int get checkedCount => _items.where((item) => item.isChecked).length;
  int get remainingCount => totalCount - checkedCount;

  Future<void> loadItems() async {
    await _planRepo.seedInitialPlansIfNeeded();
    _items = await _repository.getShoppingList();
    _loading = false;
    notifyListeners();
  }

  Future<void> addManualItem(String namaBahan, String rawMeasure) =>
      _repository.addManualItem(namaBahan, rawMeasure);

  Future<void> toggleItem(ShoppingItemModel item) =>
      _repository.toggleCheck(item);

  Future<void> deleteItem(int id) => _repository.deleteItem(id);

  Future<void> deleteCheckedItems() => _repository.deleteCheckedItems();

  Future<void> clearAll() => _repository.clearAllItems();

  @override
  void dispose() {
    _db.shoppingListVersion.removeListener(loadItems);
    super.dispose();
  }
}
