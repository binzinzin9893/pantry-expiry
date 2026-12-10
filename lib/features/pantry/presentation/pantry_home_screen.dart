import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/analytics/analytics_service.dart';
import '../../../core/i18n/app_strings.dart';
import '../../../core/paywall/paywall_gate.dart';
import '../application/pantry_controller.dart';
import '../application/shopping_list_controller.dart';
import '../domain/food_item.dart';
import 'pantry_list_screen.dart';
import 'shopping_list_screen.dart';

/// App shell with the two MVP tabs: the "use first" pantry list and the
/// shopping list. Also owns the cross-tab flow: marking an item used up
/// offers to restock it on the shopping list (SPEC section 5.3).
class PantryHomeScreen extends StatefulWidget {
  const PantryHomeScreen({
    super.key,
    required this.pantryController,
    required this.shoppingController,
    this.analyticsService = const NoOpAnalyticsService(),
    this.paywallGate = const FreeTierPaywallGate(),
    this.onUnlockProForTesting,
    this.onToggleLanguage,
  });

  final PantryController pantryController;
  final ShoppingListController shoppingController;
  final AnalyticsService analyticsService;
  final PaywallGate paywallGate;

  /// Switches the UI language (VI <-> EN) for the whole shell.
  final VoidCallback? onToggleLanguage;

  /// Local-entitlement testing hook forwarded to the pantry paywall.
  final Future<void> Function()? onUnlockProForTesting;

  @override
  State<PantryHomeScreen> createState() => _PantryHomeScreenState();
}

class _PantryHomeScreenState extends State<PantryHomeScreen> {
  int _selectedTab = 0;

  void _onItemUsedUp(BuildContext context, FoodItem item) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            context.strings.t('used_up_toast', args: {'item': item.name}),
          ),
          action: SnackBarAction(
            label: context.strings.t('shopping_add'),
            onPressed: () {
              unawaited(widget.shoppingController.addFromFoodItem(item));
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedTab,
        children: [
          PantryListScreen(
            controller: widget.pantryController,
            analyticsService: widget.analyticsService,
            paywallGate: widget.paywallGate,
            onItemUsedUp: _onItemUsedUp,
            onUnlockProForTesting: widget.onUnlockProForTesting,
            onToggleLanguage: widget.onToggleLanguage,
          ),
          ShoppingListScreen(
            controller: widget.shoppingController,
            pantryController: widget.pantryController,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) {
          setState(() => _selectedTab = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.kitchen_outlined),
            label: context.strings.t('home_title'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_cart_outlined),
            label: context.strings.t('shopping_title'),
          ),
        ],
      ),
    );
  }
}
