import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/i18n/app_strings.dart';
import 'package:pantry_expiry/core/notifications/notification_copy.dart';
import 'package:pantry_expiry/core/notifications/notification_scheduler.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/reminder_sync_service.dart';

/// Records every scheduler interaction instead of touching a platform.
class FakeNotificationScheduler implements NotificationScheduler {
  final Map<String, ExpiryReminderRequest> scheduled = {};
  final List<String> cancelled = [];
  int permissionRequests = 0;
  bool initialized = false;

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> schedule(ExpiryReminderRequest request) async {
    scheduled[request.id] = request;
  }

  @override
  Future<void> cancel(String id) async {
    cancelled.add(id);
    scheduled.remove(id);
  }
}

void main() {
  // Needed by the localized-copy test, which loads the bundled string
  // catalogue through rootBundle.
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2026, 12, 10, 8, 0);

  FoodItem milk({DateTime? expiry}) => FoodItem(
    id: 'milk',
    name: 'Milk',
    zone: StorageZone.fridge,
    expiryDate: expiry ?? DateTime(2026, 12, 20),
  );

  late InMemoryLocalStore store;
  late FakeNotificationScheduler scheduler;
  late ReminderSyncService service;

  setUp(() {
    store = InMemoryLocalStore();
    scheduler = FakeNotificationScheduler();
    service = ReminderSyncService(scheduler: scheduler, store: store);
  });

  test('schedules the planned reminders and asks permission once', () async {
    final planned = await service.syncAll([milk()], now: now);

    expect(planned, hasLength(3));
    expect(scheduler.scheduled.keys, {
      'pantry:milk:7',
      'pantry:milk:3',
      'pantry:milk:1',
    });
    expect(scheduler.permissionRequests, 1);
    expect(scheduler.scheduled['pantry:milk:1']!.body, contains('Milk'));
  });

  test('editing the expiry date replaces the old reminders', () async {
    await service.syncAll([milk()], now: now);
    final moved = milk(expiry: DateTime(2026, 12, 25));
    await service.syncAll([moved], now: now);

    expect(scheduler.cancelled, containsAll(['pantry:milk:7', 'pantry:milk:1']));
    expect(
      scheduler.scheduled['pantry:milk:7']!.scheduledAt,
      DateTime(2026, 12, 18, 9),
    );
  });

  test('deleting or using up the item cancels all of its reminders', () async {
    await service.syncAll([milk()], now: now);
    expect(scheduler.scheduled, hasLength(3));

    await service.syncAll(const [], now: now);
    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelled, hasLength(3));

    await service.syncAll([milk()], now: now);
    final usedUp = milk().copyWith(state: FoodItemState.usedUp);
    await service.syncAll([usedUp], now: now);
    expect(scheduler.scheduled, isEmpty);
  });

  test(
    'a fresh service instance cancels what a previous run scheduled',
    () async {
      await service.syncAll([milk()], now: now);

      // Simulate an app restart: new service + scheduler, same store. The
      // persisted keys are the only link to the previous run's reminders.
      final restartedScheduler = FakeNotificationScheduler();
      // Pretend the platform still holds the previous run's notifications.
      restartedScheduler.scheduled.addAll(scheduler.scheduled);
      final restartedService = ReminderSyncService(
        scheduler: restartedScheduler,
        store: store,
      );

      await restartedService.syncAll(const [], now: now);

      expect(restartedScheduler.cancelled, hasLength(3));
      expect(restartedScheduler.scheduled, isEmpty);
    },
  );

  test('schedules reminders with localized copy when copy is set', () async {
    service.copy = NotificationCopy(await AppStrings.load());

    await service.syncAll([milk()], now: now);

    expect(scheduler.scheduled['pantry:milk:7']!.title, 'Còn 7 ngày nữa');
    expect(
      scheduler.scheduled['pantry:milk:7']!.body,
      'Milk còn 7 ngày là hết hạn — lên kế hoạch dùng trong tuần này nhé.',
    );
    expect(scheduler.scheduled['pantry:milk:1']!.title, 'Ngày mai hết hạn');

    // Switching the copy language and re-syncing rewrites the wording.
    service.copy = NotificationCopy(
      (await AppStrings.load()).withLanguage(AppLanguage.en),
    );
    await service.syncAll([milk()], now: now);
    expect(scheduler.scheduled['pantry:milk:7']!.title, '7 days left');
  });

  test('no reminders planned means no permission request', () async {
    final muted = milk().copyWith(remindersEnabled: false);

    await service.syncAll([muted], now: now);

    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.permissionRequests, 0);
  });
}
