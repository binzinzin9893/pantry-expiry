import 'package:flutter/foundation.dart';

import '../../../core/paywall/paywall_gate.dart';
import '../domain/food_item.dart';
import '../domain/food_item_repository.dart';

/// Result of an attempt to add an item.
enum AddItemOutcome {
  /// The item was stored.
  added,

  /// The free-tier item limit was reached and nothing was stored. The UI
  /// should show the paywall.
  limitReached,
}

/// A deleted item plus the position it occupied, so it can be restored
/// exactly where it was (the store-level half of swipe-to-delete undo).
class RemovedFoodItem {
  const RemovedFoodItem({required this.item, required this.index});

  final FoodItem item;

  /// Index inside the controller's full item list at deletion time.
  final int index;
}

/// Owns the pantry item list for the UI.
///
/// Every mutation is persisted through the repository before listeners are
/// notified, and [onItemsChanged] fires after each change so reminder
/// scheduling (and future sync) can re-derive itself from the full list
/// instead of tracking deltas.
class PantryController extends ChangeNotifier {
  PantryController({
    required this._repository,
    this.paywallGate = const FreeTierPaywallGate(),
    this.freeItemLimit = defaultFreeItemLimit,
    this.onItemsChanged,
  });

  /// SPEC section 8.1: the free tier allows at most 50 items in storage.
  static const int defaultFreeItemLimit = 50;

  final FoodItemRepository _repository;
  final PaywallGate paywallGate;
  final int freeItemLimit;
  final Future<void> Function(List<FoodItem> items)? onItemsChanged;

  List<FoodItem> _items = const [];
  bool _isLoaded = false;
  Object? _loadError;

  bool get isLoaded => _isLoaded;
  Object? get loadError => _loadError;

  /// All stored items, including used-up and discarded ones.
  List<FoodItem> get allItems => List.unmodifiable(_items);

  /// Items currently in storage, sorted "use first": earliest expiry first,
  /// ties broken by creation time (SPEC section 7.3).
  List<FoodItem> get activeItems {
    final active = _items
        .where((item) => item.state == FoodItemState.active)
        .toList();
    active.sort((a, b) {
      final byExpiry = a.expiryDate.compareTo(b.expiryDate);
      if (byExpiry != 0) {
        return byExpiry;
      }
      return a.createdAt.compareTo(b.createdAt);
    });
    return List.unmodifiable(active);
  }

  int get activeCount =>
      _items.where((item) => item.state == FoodItemState.active).length;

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
    await _emitChanged();
  }

  /// Adds [item], unless the free-tier limit applies and is reached.
  Future<AddItemOutcome> addItem(FoodItem item) async {
    if (!paywallGate.canUse(PremiumFeature.unlimitedItems) &&
        activeCount >= freeItemLimit) {
      return AddItemOutcome.limitReached;
    }
    _items = [..._items, item];
    await _persistAndNotify();
    return AddItemOutcome.added;
  }

  Future<void> updateItem(FoodItem updated) async {
    final index = _items.indexWhere((item) => item.id == updated.id);
    if (index < 0) {
      return;
    }
    final next = [..._items];
    next[index] = updated;
    _items = next;
    await _persistAndNotify();
  }

  /// Removes the item with [id] and returns what is needed to restore it.
  Future<RemovedFoodItem?> deleteItem(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) {
      return null;
    }
    final removed = _items[index];
    _items = [..._items]..removeAt(index);
    await _persistAndNotify();
    return RemovedFoodItem(item: removed, index: index);
  }

  /// Puts a previously removed item back at (or near) its old position.
  Future<void> restoreItem(RemovedFoodItem removed) async {
    if (_items.any((item) => item.id == removed.item.id)) {
      return;
    }
    final next = [..._items];
    final index = removed.index.clamp(0, next.length);
    next.insert(index, removed.item);
    _items = next;
    await _persistAndNotify();
  }

  Future<void> markUsedUp(String id) => _setState(id, FoodItemState.usedUp);

  Future<void> markDiscarded(String id) =>
      _setState(id, FoodItemState.discarded);

  Future<void> _setState(String id, FoodItemState state) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) {
      return;
    }
    final next = [..._items];
    next[index] = next[index].copyWith(
      state: state,
      updatedAt: DateTime.now(),
    );
    _items = next;
    await _persistAndNotify();
  }

  Future<void> _persistAndNotify() async {
    // Notify first so dismiss-driven removals leave the widget tree in the
    // same frame; persistence follows immediately after.
    notifyListeners();
    await _repository.saveItems(_items);
    await _emitChanged();
  }

  Future<void> _emitChanged() async {
    final callback = onItemsChanged;
    if (callback != null) {
      await callback(List.unmodifiable(_items));
    }
  }
}
