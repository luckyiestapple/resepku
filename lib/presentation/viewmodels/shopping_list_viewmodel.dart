import 'package:flutter/foundation.dart';

import '../../data/datasources/local/app_database.dart';
import '../../data/models/shopping_item_model.dart';
import '../../data/repositories/shopping_list_repository.dart';

/// ViewModel managing the per-user auto-merged SQLite `shopping_list`,
/// manual entries, checkbox toggles, and purchased-item cleanup.
class ShoppingListViewModel extends ChangeNotifier {
  ShoppingListViewModel({
    this._userId,
    ShoppingListRepository? repository,
    AppDatabase? database,
  }) : _repository = repository ?? ShoppingListRepository(),
       _db = database ?? AppDatabase.instance {
    _db.shoppingListVersion.addListener(loadItems);
  }

  final ShoppingListRepository _repository;
  final AppDatabase _db;

  int? _userId;
  List<ShoppingItemModel> _items = const [];
  bool _loading = true;

  List<ShoppingItemModel> get items => _items;
  bool get loading => _loading;

  int get totalCount => _items.length;
  int get checkedCount => _items.where((item) => item.isChecked).length;
  int get remainingCount => totalCount - checkedCount;

  void setUserId(int? userId) {
    if (_userId == userId) return;
    _userId = userId;
    loadItems();
  }

  Future<void> loadItems() async {
    final userId = _userId;
    if (userId == null) {
      _items = const [];
      _loading = false;
      notifyListeners();
      return;
    }

    _items = await _repository.getShoppingList(userId: userId);
    _loading = false;
    notifyListeners();
  }

  Future<void> addManualItem(String namaBahan, String rawMeasure) async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.addManualItem(namaBahan, rawMeasure, userId: userId);
  }

  Future<bool> toggleItem(ShoppingItemModel item) async {
    final userId = _userId;
    if (userId == null) return false;
    final wasReset = await _repository.toggleCheck(item, userId: userId);
    await loadItems();
    return wasReset;
  }

  Future<void> deleteItem(int id) async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.deleteItem(id, userId: userId);
  }

  Future<void> deleteCheckedItems() async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.deleteCheckedItems(userId: userId);
  }

  Future<void> clearAll() async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.clearAllItems(userId: userId);
  }

  @override
  void dispose() {
    _db.shoppingListVersion.removeListener(loadItems);
    super.dispose();
  }
}
