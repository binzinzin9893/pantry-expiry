import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/reminder_planner.dart';

void main() {
  const planner = ReminderPlanner();
  final now = DateTime(2026, 12, 10, 8, 0); // 08:00, before the 09:00 slot

  FoodItem item({
    required String id,
    required DateTime expiry,
    FoodItemState state = FoodItemState.active,
    bool remindersEnabled = true,
    List<int> offsets = const [7, 3, 1],
  }) {
    return FoodItem(
      id: id,
      name: 'Item $id',
      zone: StorageZone.fridge,
      expiryDate: expiry,
      state: state,
      remindersEnabled: remindersEnabled,
      reminderOffsetsDays: offsets,
    );
  }

  test('plans 7/3/1-day reminders at 09:00 for a far-out item', () {
    final planned = planner.plan(
      [item(id: 'milk', expiry: DateTime(2026, 12, 20))],
      now: now,
    );

    expect(planned.map((r) => r.scheduledAt), [
      DateTime(2026, 12, 13, 9),
      DateTime(2026, 12, 17, 9),
      DateTime(2026, 12, 19, 9),
    ]);
    expect(planned.map((r) => r.key), [
      'pantry:milk:7',
      'pantry:milk:3',
      'pantry:milk:1',
    ]);
  });

  test('drops offsets whose moment has already passed', () {
    // Expires in 2 days: the 7-day and 3-day moments are in the past.
    final planned = planner.plan(
      [item(id: 'fish', expiry: DateTime(2026, 12, 12))],
      now: now,
    );

    expect(planned, hasLength(1));
    expect(planned.single.offsetDays, 1);
    expect(planned.single.scheduledAt, DateTime(2026, 12, 11, 9));
  });

  test('a reminder later today still counts, one earlier today does not', () {
    final morning = item(id: 'a', expiry: DateTime(2026, 12, 11));
    expect(
      planner.plan([morning], now: DateTime(2026, 12, 10, 8, 59)),
      hasLength(1),
      reason: 'the 1-day reminder fires today at 09:00, still ahead',
    );
    expect(
      planner.plan([morning], now: DateTime(2026, 12, 10, 9, 0)),
      isEmpty,
      reason: 'at exactly 09:00 the moment is no longer in the future',
    );
  });

  test('skips used-up, discarded and reminder-disabled items', () {
    final planned = planner.plan(
      [
        item(
          id: 'used',
          expiry: DateTime(2026, 12, 20),
          state: FoodItemState.usedUp,
        ),
        item(
          id: 'binned',
          expiry: DateTime(2026, 12, 20),
          state: FoodItemState.discarded,
        ),
        item(
          id: 'muted',
          expiry: DateTime(2026, 12, 20),
          remindersEnabled: false,
        ),
      ],
      now: now,
    );

    expect(planned, isEmpty);
  });

  test('honours custom offsets and a custom reminder hour', () {
    const custom = ReminderPlanner(reminderHour: 18);
    final planned = custom.plan(
      [
        item(
          id: 'rice',
          expiry: DateTime(2026, 12, 20),
          offsets: const [5, 0],
        ),
      ],
      now: now,
    );

    expect(planned.map((r) => r.scheduledAt), [
      DateTime(2026, 12, 15, 18),
      DateTime(2026, 12, 20, 18),
    ]);
  });
}
