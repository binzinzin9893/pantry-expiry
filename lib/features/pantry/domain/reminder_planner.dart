import '../../../core/notifications/notification_copy.dart';
import '../../../core/notifications/notification_scheduler.dart';
import 'food_item.dart';

/// One reminder derived from a [FoodItem]: fire at 09:00 local time,
/// [offsetDays] before the item's expiry date (SPEC section 4.1.C).
class PlannedReminder {
  const PlannedReminder({
    required this.itemId,
    required this.offsetDays,
    required this.scheduledAt,
  });

  final String itemId;
  final int offsetDays;
  final DateTime scheduledAt;

  /// Stable key used as the notification id across schedule/cancel.
  String get key => 'pantry:$itemId:$offsetDays';

  /// Builds the platform request for this reminder.
  ///
  /// When [copy] resolves catalogue text for this offset (7/3/1 days or
  /// the expiry day), the localized title/body are used. Custom offsets
  /// use the catalogue's generic localized copy instead. The hard-coded
  /// English copy below remains only as the last resort for when no
  /// catalogue is loaded at all.
  ExpiryReminderRequest toRequest(
    FoodItem item, {
    NotificationCopy copy = const NotificationCopy(),
  }) {
    final localizedTitle = copy.titleFor(offsetDays);
    final localizedBody = copy.bodyFor(offsetDays, item.name);
    if (localizedTitle != null && localizedBody != null) {
      return ExpiryReminderRequest(
        id: key,
        title: localizedTitle,
        body: localizedBody,
        scheduledAt: scheduledAt,
      );
    }
    final genericBody = copy.genericBodyFor(offsetDays, item.name);
    if (genericBody != null) {
      return ExpiryReminderRequest(
        id: key,
        title: copy.genericTitle ?? 'Pantry Expiry',
        body: genericBody,
        scheduledAt: scheduledAt,
      );
    }
    final when = offsetDays == 0
        ? 'today'
        : offsetDays == 1
        ? 'tomorrow'
        : 'in $offsetDays days';
    return ExpiryReminderRequest(
      id: key,
      title: 'Pantry Expiry',
      body: '"${item.name}" expires $when.',
      scheduledAt: scheduledAt,
    );
  }
}

/// Pure reminder planning: derives the full desired reminder set from the
/// item list. No platform calls, so every rule is unit-testable.
///
/// Rules (SPEC sections 4.1.C and 10.1.4):
/// - Only active items with reminders enabled produce reminders.
/// - One reminder per configured offset (default 7/3/1 days).
/// - A reminder is planned only when its moment is still in the future.
/// - All reminders fire at [reminderHour]:00 local time (default 09:00).
class ReminderPlanner {
  const ReminderPlanner({this.reminderHour = 9});

  final int reminderHour;

  List<PlannedReminder> plan(List<FoodItem> items, {required DateTime now}) {
    final planned = <PlannedReminder>[];
    for (final item in items) {
      if (item.state != FoodItemState.active || !item.remindersEnabled) {
        continue;
      }
      for (final offset in item.reminderOffsetsDays) {
        final day = item.expiryDate.subtract(Duration(days: offset));
        final scheduledAt = DateTime(
          day.year,
          day.month,
          day.day,
          reminderHour,
        );
        if (scheduledAt.isAfter(now)) {
          planned.add(
            PlannedReminder(
              itemId: item.id,
              offsetDays: offset,
              scheduledAt: scheduledAt,
            ),
          );
        }
      }
    }
    planned.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return List.unmodifiable(planned);
  }
}
