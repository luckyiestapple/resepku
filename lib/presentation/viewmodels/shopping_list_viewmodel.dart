import 'package:flutter/foundation.dart';

import '../../data/datasources/local/app_database.dart';
import '../../data/models/shopping_item_model.dart';
import '../../data/repositories/shopping_list_repository.dart';

/// Grouped view representation combining matching ingredient names across recipes.
class GroupedShoppingItem {
  GroupedShoppingItem({
    required this.displayName,
    required this.ids,
    required this.measures,
    required this.recipes,
    required this.allChecked,
  });

  final String displayName;
  final List<int> ids;
  final List<String> measures;
  final Set<String> recipes;
  bool allChecked;
}

/// ViewModel managing the SQLite shopping list, manual items, checked removal,
/// and smart ingredient grouping.
class ShoppingListViewModel extends ChangeNotifier {
  ShoppingListViewModel({
    ShoppingListRepository? repository,
    AppDatabase? database,
  }) : _repository = repository ?? ShoppingListRepository(),
       _db = database ?? AppDatabase.instance {
    _db.shoppingListVersion.addListener(loadItems);
  }

  final ShoppingListRepository _repository;
  final AppDatabase _db;

  List<ShoppingItemModel> _items = const [];
  bool _loading = true;
  bool _groupSimilar = true;

  List<ShoppingItemModel> get items => _items;
  bool get loading => _loading;
  bool get groupSimilar => _groupSimilar;

  int get totalCount => _items.length;
  int get checkedCount => _items.where((item) => item.isChecked).length;
  int get remainingCount => totalCount - checkedCount;

  Future<void> loadItems() async {
    _items = await _repository.getShoppingList();
    _loading = false;
    notifyListeners();
  }

  void setGroupSimilar(bool value) {
    _groupSimilar = value;
    notifyListeners();
  }

  List<GroupedShoppingItem> get groupedItems {
    final map = <String, GroupedShoppingItem>{};
    for (final item in _items) {
      final key = item.ingredient.trim().toLowerCase();
      final existing = map[key];
      if (existing == null) {
        map[key] = GroupedShoppingItem(
          displayName: item.ingredient,
          ids: [item.id],
          measures: [if (item.measure.isNotEmpty) item.measure],
          recipes: {if (item.recipeName.isNotEmpty) item.recipeName},
          allChecked: item.isChecked,
        );
      } else {
        existing.ids.add(item.id);
        if (item.measure.isNotEmpty) existing.measures.add(item.measure);
        if (item.recipeName.isNotEmpty) existing.recipes.add(item.recipeName);
        existing.allChecked = existing.allChecked && item.isChecked;
      }
    }
    final list = map.values.toList()
      ..sort((a, b) {
        if (a.allChecked != b.allChecked) return a.allChecked ? 1 : -1;
        return a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
      });
    return list;
  }

  Future<void> addManualItem(String ingredient, String measure) =>
      _repository.addManualItem(ingredient, measure);

  Future<void> toggleItem(ShoppingItemModel item) =>
      _repository.toggleCheck(item);

  Future<void> toggleGroup(GroupedShoppingItem group, bool checked) =>
      _repository.setItemsChecked(group.ids, checked);

  Future<void> deleteItem(int id) => _repository.deleteItem(id);

  Future<void> deleteGroup(GroupedShoppingItem group) async {
    for (final id in group.ids) {
      await _repository.deleteItem(id);
    }
  }

  Future<void> deleteCheckedItems() => _repository.deleteCheckedItems();

  Future<void> clearAll() => _repository.clearAllItems();

  @override
  void dispose() {
    _db.shoppingListVersion.removeListener(loadItems);
    super.dispose();
  }
}
