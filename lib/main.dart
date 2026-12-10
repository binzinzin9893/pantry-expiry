import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/i18n/app_strings.dart';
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
  // The Android channel name/description come from the string catalogue
  // (default language) so the system settings show localized text; a
  // catalogue failure keeps the English defaults.
  var channelName = 'Expiry reminders';
  var channelDescription =
      'Reminders before food items reach their expiry date.';
  try {
    final strings = await AppStrings.load();
    channelName = strings.t('notif_channel_name');
    channelDescription = strings.t('notif_channel_description');
  } catch (_) {
    // Keep the English defaults above.
  }
  final notificationScheduler = LocalNotificationsScheduler(
    channelName: channelName,
    channelDescription: channelDescription,
  );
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
