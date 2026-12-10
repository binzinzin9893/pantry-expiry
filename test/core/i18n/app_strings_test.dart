import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/i18n/app_strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const fixture = '''
  {
    "meta": {"version": "test"},
    "home": {
      "home_title": {"vi": "Tủ của bạn", "en": "Your pantry"},
      "days_left": {"vi": "Còn {n} ngày", "en": "{n} days left"}
    }
  }
  ''';

  test('parses the catalogue and substitutes placeholders', () {
    final strings = AppStrings.parse(fixture);

    expect(strings.keyCount, 2);
    expect(strings.t('home_title'), 'Tủ của bạn');
    expect(strings.t('days_left', args: {'n': '5'}), 'Còn 5 ngày');
    expect(
      strings.withLanguage(AppLanguage.en).t('days_left', args: {'n': '5'}),
      '5 days left',
    );
  });

  test('missing keys fall back to the key itself', () {
    final strings = AppStrings.parse(fixture);
    expect(strings.t('no_such_key'), 'no_such_key');
    expect(AppStrings.unloaded.t('home_title'), 'home_title');
  });

  test('fallback for a language gap is the English text, not the raw key',
      () {
    const gapFixture = '''
  {
    "home": {
      "only_en": {"en": "Only in English"},
      "only_vi": {"vi": "Chỉ có tiếng Việt"}
    }
  }
  ''';
    final vi = AppStrings.parse(gapFixture);
    final en = AppStrings.parse(gapFixture, language: AppLanguage.en);

    // Missing in the active language -> English text.
    expect(vi.t('only_en'), 'Only in English');
    expect(en.t('only_en'), 'Only in English');
    // Missing in English too -> the key itself (and a log line).
    expect(en.t('only_vi'), 'only_vi');
  });

  test('the bundled catalogue ships all 116 verified string pairs', () async {
    final vi = await AppStrings.load();
    final en = await AppStrings.load(language: AppLanguage.en);

    expect(vi.keyCount, 116);
    for (final key in [
      'app_name',
      'btn_save',
      'home_title',
      'add_title',
      'onboard_1_title',
      'onboard_2_title',
      'onboard_3_title',
      'paywall_headline',
      'shopping_title',
      'zone_fridge',
      'zone_freezer',
      'zone_pantry',
    ]) {
      expect(vi.t(key), isNot(key), reason: 'VI missing $key');
      expect(en.t(key), isNot(key), reason: 'EN missing $key');
      expect(vi.t(key), isNotEmpty);
      expect(en.t(key), isNotEmpty);
    }
    // Spot-check the exact verified wording, in both languages.
    expect(vi.t('onboard_1_title'), 'Ghi món trong vài giây');
    expect(en.t('onboard_1_title'), 'Log items in seconds');
    expect(vi.t('zone_freezer'), 'Tủ đông');
    expect(en.t('zone_freezer'), 'Freezer');
  });
}
