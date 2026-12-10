import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/i18n/app_strings.dart';
import 'package:pantry_expiry/core/notifications/notification_copy.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/reminder_planner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppStrings vi;
  late AppStrings en;

  setUpAll(() async {
    vi = await AppStrings.load();
    en = await AppStrings.load(language: AppLanguage.en);
  });

  test('resolves the catalogue copy for 7/3/1/0-day reminders in VI', () {
    final copy = NotificationCopy(vi);

    expect(copy.titleFor(7), 'Còn 7 ngày nữa');
    expect(copy.bodyFor(7, 'Sữa'), 'Sữa còn 7 ngày là hết hạn — lên kế hoạch dùng trong tuần này nhé.');
    expect(copy.titleFor(3), 'Còn 3 ngày nữa');
    expect(copy.bodyFor(3, 'Sữa'), 'Sữa còn 3 ngày nữa là hết hạn.');
    expect(copy.titleFor(1), 'Ngày mai hết hạn');
    expect(copy.bodyFor(1, 'Sữa'), 'Sữa hết hạn vào ngày mai — dùng hôm nay là vừa.');
    expect(copy.titleFor(0), 'Đã hết hạn');
    expect(copy.bodyFor(0, 'Sữa'), 'Sữa đã hết hạn — kiểm tra trước khi dùng nhé.');
  });

  test('resolves the same copy in EN when the language is EN', () {
    final copy = NotificationCopy(en);

    expect(copy.titleFor(7), '7 days left');
    expect(copy.bodyFor(7, 'Milk'), 'Milk expires in 7 days — plan to use it this week.');
    expect(copy.titleFor(1), 'Expires tomorrow');
    expect(copy.bodyFor(0, 'Milk'), 'Milk has expired — check it before using it.');
  });

  test('resolves the permission-priming pair in both languages', () {
    expect(
      NotificationCopy(vi).permissionTitle,
      'Bật thông báo để không bỏ lỡ hạn dùng',
    );
    expect(
      NotificationCopy(vi).permissionBody,
      'App chỉ nhắc khi món sắp hết hạn — không quảng cáo, không làm phiền.',
    );
    expect(
      NotificationCopy(en).permissionTitle,
      'Turn on notifications so you never miss an expiry date',
    );
  });

  test('generic copy covers custom offsets in both languages', () {
    expect(
      NotificationCopy(vi).genericBodyFor(5, 'Sữa'),
      '"Sữa" còn 5 ngày nữa là hết hạn.',
    );
    expect(
      NotificationCopy(en).genericBodyFor(5, 'Milk'),
      '"Milk" expires in 5 days.',
    );
    expect(
      NotificationCopy(vi).genericBodyFor(0, 'Sữa'),
      '"Sữa" hết hạn hôm nay.',
    );
    expect(
      NotificationCopy(en).genericBodyFor(1, 'Milk'),
      '"Milk" expires tomorrow.',
    );
    expect(NotificationCopy(vi).genericTitle, 'Pantry Expiry');
    expect(const NotificationCopy().genericBodyFor(5, 'Sữa'), isNull);
    expect(NotificationCopy(vi).genericBodyFor(-1, 'Sữa'), isNull);
  });

  test('returns null without a catalogue or for custom offsets', () {
    expect(const NotificationCopy().titleFor(7), isNull);
    expect(const NotificationCopy().bodyFor(7, 'Sữa'), isNull);
    expect(const NotificationCopy().permissionTitle, isNull);
    expect(NotificationCopy(AppStrings.unloaded).titleFor(7), isNull);
    // Offsets outside the catalogue set keep the fallback copy.
    expect(NotificationCopy(vi).titleFor(5), isNull);
    expect(NotificationCopy(vi).bodyFor(5, 'Sữa'), isNull);
  });

  group('PlannedReminder.toRequest', () {
    final item = FoodItem(
      id: 'milk',
      name: 'Sữa tươi',
      zone: StorageZone.fridge,
      expiryDate: DateTime(2026, 12, 20),
    );

    PlannedReminder reminder(int offset) => PlannedReminder(
      itemId: 'milk',
      offsetDays: offset,
      scheduledAt: DateTime(2026, 12, 13, 9),
    );

    test('uses localized copy when the catalogue resolves it', () {
      final request = reminder(7).toRequest(item, copy: NotificationCopy(vi));

      expect(request.title, 'Còn 7 ngày nữa');
      expect(
        request.body,
        'Sữa tươi còn 7 ngày là hết hạn — lên kế hoạch dùng trong tuần này nhé.',
      );
      expect(request.id, 'pantry:milk:7');
    });

    test('falls back to the original English copy without a catalogue', () {
      final request = reminder(7).toRequest(item);

      expect(request.title, 'Pantry Expiry');
      expect(request.body, '"Sữa tươi" expires in 7 days.');
    });

    test('uses the generic localized copy for custom offsets', () {
      final request = reminder(5).toRequest(item, copy: NotificationCopy(vi));

      expect(request.title, 'Pantry Expiry');
      expect(request.body, '"Sữa tươi" còn 5 ngày nữa là hết hạn.');
    });
  });
}
