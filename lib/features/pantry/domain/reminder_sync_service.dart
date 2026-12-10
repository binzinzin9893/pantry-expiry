import 'dart:convert';

import '../../../core/notifications/notification_copy.dart';
import '../../../core/notifications/notification_scheduler.dart';
import '../../../core/storage/local_store.dart';
import 'food_item.dart';
import 'reminder_planner.dart';

/// Keeps platform notifications in sync with the pantry item list.
///
/// Strategy: full re-derivation instead of delta tracking. The keys of the
/// reminders scheduled by the previous sync are persisted in the
/// [LocalStore]; each sync cancels exactly those, then schedules the newly
/// planned set and stores its keys. This stays correct across edits,
/// deletions, state changes and app restarts without the feature layer
/// having to know which mutation happened.
class ReminderSyncService {
  ReminderSyncService({
    required this._scheduler,
    required this._store,
    this.planner = const ReminderPlanner(),
    this.storageKey = 'pantry.reminder_keys.v1',
  });

  final NotificationScheduler _scheduler;
  final LocalStore _store;
  final ReminderPlanner planner;
  final String storageKey;

  /// Localized notification copy used for newly scheduled reminders.
  /// Mutable because the UI language can change at runtime; the host
  /// updates it (and re-syncs) when the language toggles. Defaults to
  /// no catalogue, which keeps the planner's English fallback copy.
  NotificationCopy copy = const NotificationCopy();

  /// Reconciles scheduled notifications with [items] as of [now].
  ///
  /// Returns the reminders that are scheduled after the sync.
  Future<List<PlannedReminder>> syncAll(
    List<FoodItem> items, {
    DateTime? now,
  }) async {
    final effectiveNow = now ?? DateTime.now();
    await _scheduler.initialize();

    final previousKeys = await _loadKeys();
    for (final key in previousKeys) {
      await _scheduler.cancel(key);
    }

    final planned = planner.plan(items, now: effectiveNow);
    if (planned.isNotEmpty) {
      // Contextual permission request (SPEC section 5.1): only ask when
      // there is actually a reminder worth notifying about.
      await _scheduler.requestPermissions();
    }

    final itemsById = {for (final item in items) item.id: item};
    for (final reminder in planned) {
      final item = itemsById[reminder.itemId];
      if (item == null) {
        continue;
      }
      await _scheduler.schedule(reminder.toRequest(item, copy: copy));
    }

    await _store.write(
      storageKey,
      jsonEncode(planned.map((reminder) => reminder.key).toList()),
    );
    return planned;
  }

  Future<List<String>> _loadKeys() async {
    final raw = await _store.read(storageKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      return const [];
    }
    return decoded.map((value) => value as String).toList(growable: false);
  }
}
