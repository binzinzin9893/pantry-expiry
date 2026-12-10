import 'dart:async';
import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

import 'core/analytics/analytics_service.dart';
import 'core/i18n/app_strings.dart';
import 'core/notifications/notification_copy.dart';
import 'core/notifications/notification_scheduler.dart';
import 'core/paywall/local_entitlement_gate.dart';
import 'core/paywall/paywall_gate.dart';
import 'core/storage/local_store.dart';
import 'core/theme/app_theme.dart';
import 'features/pantry/application/pantry_controller.dart';
import 'features/pantry/application/shopping_list_controller.dart';
import 'features/pantry/domain/food_item.dart';
import 'features/pantry/domain/food_item_repository.dart';
import 'features/pantry/domain/reminder_sync_service.dart';
import 'features/pantry/domain/shopping_item_repository.dart';
import 'features/pantry/presentation/onboarding_screen.dart';
import 'features/pantry/presentation/pantry_home_screen.dart';

/// Root widget and composition point for shared-core services.
class PantryExpiryApp extends StatefulWidget {
  const PantryExpiryApp({
    super.key,
    required this.foodItemRepository,
    this.shoppingItemRepository,
    this.analyticsService = const NoOpAnalyticsService(),
    this.paywallGate = const FreeTierPaywallGate(),
    this.notificationScheduler = const NoOpNotificationScheduler(),
    this.localStore,
    this.appStrings,
  });

  final FoodItemRepository foodItemRepository;

  /// Defaults to a repository over [localStore] (or an in-memory store)
  /// when not supplied, which keeps tests and previews self-contained.
  final ShoppingItemRepository? shoppingItemRepository;
  final AnalyticsService analyticsService;
  final PaywallGate paywallGate;
  final NotificationScheduler notificationScheduler;

  /// Store shared by auxiliary feature state (scheduled reminder keys).
  /// Defaults to an in-memory store, which is what tests and previews want.
  final LocalStore? localStore;

  /// Pre-loaded string catalogue. Production leaves this null and the app
  /// loads the bundled asset itself; tests inject a catalogue loaded via
  /// `tester.runAsync`, because asset futures started inside a widget
  /// test's fake-async zone may never complete in later tests of a file.
  final AppStrings? appStrings;

  @override
  State<PantryExpiryApp> createState() => _PantryExpiryAppState();
}

class _PantryExpiryAppState extends State<PantryExpiryApp> {
  static const String _onboardingDoneKey = 'onboarding_done';

  late final PantryController _pantryController;
  late final ShoppingListController _shoppingController;
  late final ReminderSyncService _reminderSync;
  late final LocalStore _store;

  AppStrings? _strings;
  AppLanguage _language = AppLanguage.vi;
  bool _onboardingResolved = false;
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    final store = widget.localStore ?? InMemoryLocalStore();
    _store = store;
    _reminderSync = ReminderSyncService(
      scheduler: widget.notificationScheduler,
      store: store,
    );
    _pantryController = PantryController(
      repository: widget.foodItemRepository,
      paywallGate: widget.paywallGate,
      onItemsChanged: _syncReminders,
    );
    _shoppingController = ShoppingListController(
      repository:
          widget.shoppingItemRepository ?? StoredShoppingItemRepository(store),
    );
    unawaited(_pantryController.load());
    unawaited(_shoppingController.load());
    unawaited(_loadUiPreferences());
  }

  /// Loads the string catalogue and the first-run onboarding flag.
  ///
  /// A catalogue failure must not brick the app: lookups then fall back to
  /// their keys, and onboarding is treated as already seen.
  Future<void> _loadUiPreferences() async {
    AppStrings strings;
    final injected = widget.appStrings;
    if (injected != null) {
      strings = injected.withLanguage(_language);
    } else {
      try {
        strings = await AppStrings.load(language: _language);
      } catch (_) {
        strings = AppStrings.unloaded.withLanguage(_language);
      }
    }
    var onboardingDone = true;
    try {
      onboardingDone = await _store.read(_onboardingDoneKey) == 'true';
    } catch (_) {
      // Keep the conservative default: never trap the user in onboarding.
    }
    _reminderSync.copy = NotificationCopy(strings);
    if (!mounted) {
      return;
    }
    setState(() {
      _strings = strings;
      _onboardingResolved = true;
      _showOnboarding = !onboardingDone;
    });
  }

  Future<void> _finishOnboarding() async {
    setState(() => _showOnboarding = false);
    try {
      await _store.write(_onboardingDoneKey, 'true');
    } catch (_) {
      // Non-fatal: onboarding may simply show again on the next launch.
    }
  }

  void _toggleLanguage() {
    final strings = _strings;
    if (strings == null) {
      return;
    }
    setState(() {
      _language = _language.toggled;
      _strings = strings.withLanguage(_language);
    });
    // Already-scheduled notifications keep the language they were
    // created with, so re-sync to rewrite their copy in the new one.
    _reminderSync.copy = NotificationCopy(_strings);
    unawaited(_syncReminders(_pantryController.allItems));
  }

  /// Reminder sync must never break the pantry flow: a platform
  /// notification failure is logged and swallowed here.
  Future<void> _syncReminders(List<FoodItem> items) async {
    try {
      await _reminderSync.syncAll(items);
    } catch (error, stackTrace) {
      developer.log(
        'Reminder sync failed: $error',
        name: 'PantryExpiry.Notifications',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  void dispose() {
    _pantryController.dispose();
    _shoppingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = _strings;
    final ready = strings != null && _onboardingResolved;

    // The scope wraps MaterialApp, NOT just the home route: dialogs,
    // bottom sheets and pushed routes live in the Navigator's overlay as
    // siblings of the home route, so a scope placed inside `home` is
    // invisible to them and their lookups degrade to raw keys (the
    // shopping-dialog bug found on device, 2026-12-10). Above the
    // Navigator, every route sees the same catalogue.
    return AppStringsScope(
      strings: strings ?? AppStrings.unloaded.withLanguage(_language),
      child: MaterialApp(
        title: 'Pantry Expiry',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        // Desktop windows can be far wider than a phone: cap the content
        // column so lists/forms stay readable instead of stretching edge
        // to edge. No effect at phone widths.
        builder: (context, child) {
          if (child == null) {
            return const SizedBox.shrink();
          }
          final width = MediaQuery.sizeOf(context).width;
          if (width <= 900) {
            return child;
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: child,
            ),
          );
        },
        home: !ready
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : _showOnboarding
            ? OnboardingScreen(onFinished: () => unawaited(_finishOnboarding()))
            : PantryHomeScreen(
                pantryController: _pantryController,
                shoppingController: _shoppingController,
                analyticsService: widget.analyticsService,
                paywallGate: widget.paywallGate,
                onToggleLanguage: _toggleLanguage,
                onUnlockProForTesting: switch (widget.paywallGate) {
                  final LocalEntitlementGate gate => () => gate.setProUnlocked(
                    true,
                  ),
                  _ => null,
                },
              ),
      ),
    );
  }
}
