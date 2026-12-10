import 'package:flutter/foundation.dart';

import '../domain/food_item.dart';
import '../domain/shopping_item.dart';
import '../domain/shopping_item_repository.dart';

/// Owns the shopping list for the UI. Every mutation is persisted through
/// the repository before listeners are notified.
class ShoppingListController extends ChangeNotifier {
  ShoppingListController({required this._repository});

  final ShoppingItemRepository _repository;

  List<ShoppingItem> _items = const [];
  bool _isLoaded = false;
  Object? _loadError;

  bool get isLoaded => _isLoaded;
  Object? get loadError => _loadError;

  /// Entries to buy first (oldest first), purchased entries last.
  List<ShoppingItem> get items {
    final sorted = [..._items]..sort((a, b) {
      if (a.isPurchased != b.isPurchased) {
        return a.isPurchased ? 1 : -1;
      }
      return a.createdAt.compareTo(b.createdAt);
    });
    return List.unmodifiable(sorted);
  }

  Future<void> load() async {
    try {
      _items = await _repository.loadItems();
      _loadError = null;
    } catch (error) {
      _items = const [];
      _loadError = error;
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<ShoppingItem> addManual({
    required String name,
    double quantity = 1,
    String unit = 'item',
  }) async {
    final item = ShoppingItem(
      id: 'shop-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      quantity: quantity,
      unit: unit,
    );
    _items = [..._items, item];
    await _persistAndNotify();
    return item;
  }

  /// Adds a restock entry for a pantry [source] item. No-ops when an
  /// unpurchased entry for the same source already exists, so tapping
  /// "add" twice (or accepting the same suggestion twice) never duplicates.
  Future<void> addFromFoodItem(FoodItem source) async {
    final alreadyListed = _items.any(
      (entry) =>
          !entry.isPurchased && entry.sourceFoodItemId == source.id,
    );
    if (alreadyListed) {
      return;
    }
    _items = [
      ..._items,
      ShoppingItem(
        id: 'shop-${DateTime.now().microsecondsSinceEpoch}',
        name: source.name,
        quantity: source.quantity,
        unit: source.unit,
        sourceFoodItemId: source.id,
      ),
    ];
    await _persistAndNotify();
  }

  Future<void> setPurchased(String id, bool purchased) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) {
      return;
    }
    final next = [..._items];
    next[index] = next[index].copyWith(isPurchased: purchased);
    _items = next;
    await _persistAndNotify();
  }

  Future<void> removeItem(String id) async {
    _items = _items.where((item) => item.id != id).toList();
    await _persistAndNotify();
  }

  /// Restock suggestions derived from the pantry list: items that were just
  /// used up, plus active items that have already expired (SPEC section
  /// 4.1.E). Discarded items are never suggested — the user threw them away
  /// on purpose. Items already on the list are excluded.
  List<FoodItem> suggestions(List<FoodItem> pantryItems) {
    final listedSourceIds = _items
        .where((entry) => !entry.isPurchased && entry.sourceFoodItemId != null)
        .map((entry) => entry.sourceFoodItemId)
        .toSet();
    return pantryItems
        .where((item) {
          if (listedSourceIds.contains(item.id)) {
            return false;
          }
          return item.state == FoodItemState.usedUp ||
              (item.state == FoodItemState.active &&
                  item.status() == ExpiryStatus.expired);
        })
        .toList(growable: false);
  }

  Future<void> _persistAndNotify() async {
    notifyListeners();
    await _repository.saveItems(_items);
  }
}
