import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/notifications/local_notifications_scheduler.dart';
import 'core/paywall/local_entitlement_gate.dart';
import 'core/storage/file_local_store.dart';
import 'features/pantry/domain/food_item_repository.dart';
import 'features/pantry/domain/shopping_item_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Production persistence: one JSON file per key inside the app's documents
  // directory, so pantry data survives process death and device restarts.
  final documentsDirectory = await getApplicationDocumentsDirectory();
  final localStore = FileLocalStore(documentsDirectory.path);
  final foodItemRepository = StoredFoodItemRepository(localStore);

  // Warm up the notification plugin (timezone + channels) in the
  // background; scheduling also initialises lazily on first use, and the
  // permission prompt itself is deferred until the first reminder exists.
  final notificationScheduler = LocalNotificationsScheduler();
  unawaited(notificationScheduler.initialize());

  // Local entitlement gate: the Pro flag lives on the device so Free/Pro
  // flows can be exercised before store billing exists.
  final entitlementGate = LocalEntitlementGate(localStore);
  await entitlementGate.load();

  runApp(
    PantryExpiryApp(
      foodItemRepository: foodItemRepository,
      shoppingItemRepository: StoredShoppingItemRepository(localStore),
      paywallGate: entitlementGate,
      notificationScheduler: notificationScheduler,
      localStore: localStore,
    ),
  );
}
