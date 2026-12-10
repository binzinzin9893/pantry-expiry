import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/notifications/local_notifications_scheduler.dart';

void main() {
  test('notificationIdForKey is deterministic across calls', () {
    const key = 'pantry:item-42:7';

    expect(notificationIdForKey(key), notificationIdForKey(key));
  });

  test('notificationIdForKey stays inside the positive int32 range', () {
    for (final key in ['a', 'pantry:x:1', 'pantry:long-item-id-123:3', '']) {
      final id = notificationIdForKey(key);
      expect(id, greaterThanOrEqualTo(0));
      expect(id, lessThanOrEqualTo(0x7fffffff));
    }
  });

  test('different reminder keys map to different notification ids', () {
    final ids = {
      notificationIdForKey('pantry:item-1:7'),
      notificationIdForKey('pantry:item-1:3'),
      notificationIdForKey('pantry:item-1:1'),
      notificationIdForKey('pantry:item-2:7'),
    };

    expect(ids, hasLength(4));
  });
}
