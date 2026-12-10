import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry_expiry/core/i18n/app_strings.dart';
import 'package:pantry_expiry/features/pantry/domain/barcode_prefill.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/presentation/barcode_scan_screen.dart';
import 'package:pantry_expiry/features/pantry/presentation/food_item_form_screen.dart';

import '../../helpers/dismiss_onboarding.dart';

/// Barcode slice UI: the permission-denied explanation in both
/// languages, and the add form pre-filled from a scan (remembered and
/// unknown codes) saving the barcode with the item.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpDenied(
    WidgetTester tester,
    AppLanguage language, {
    required List<String> taps,
  }) async {
    final strings = await tester.runAsync(
      () => AppStrings.load(language: language),
    );
    await tester.pumpWidget(
      AppStringsScope(
        strings: strings!,
        child: MaterialApp(
          home: Scaffold(
            body: BarcodePermissionDeniedView(
              onOpenSettings: () => taps.add('settings'),
              onEnterManually: () => taps.add('manual'),
              onPickFromLibrary: () => taps.add('gallery'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('permission denied explains itself in Vietnamese', (
    tester,
  ) async {
    final taps = <String>[];
    await pumpDenied(tester, AppLanguage.vi, taps: taps);

    expect(find.text('Quyền camera đang tắt'), findsOneWidget);
    expect(find.text('Mở cài đặt'), findsOneWidget);
    expect(find.text('Thêm bằng tay'), findsOneWidget);
    expect(
      find.text('Chọn ảnh mã vạch từ thư viện'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('scan-manual-button')));
    await tester.tap(find.byKey(const ValueKey('scan-open-settings-button')));
    expect(taps, ['manual', 'settings']);
  });

  testWidgets('permission denied explains itself in English', (tester) async {
    final taps = <String>[];
    await pumpDenied(tester, AppLanguage.en, taps: taps);

    expect(find.text('Camera permission is off'), findsOneWidget);
    expect(find.text('Open settings'), findsOneWidget);
    expect(find.text('Add by hand instead'), findsOneWidget);
    // No Vietnamese leaks into the English UI.
    expect(find.text('Quyền camera đang tắt'), findsNothing);
  });

  Future<FoodItem? Function()> pumpFormAndSave(
    WidgetTester tester,
    BarcodePrefill prefill,
  ) async {
    final strings = await loadTestStrings(tester);
    // Tall surface so the whole form (incl. the save button at the end
    // of its lazy ListView) is built without scrolling.
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FoodItem? saved;
    await tester.pumpWidget(
      AppStringsScope(
        strings: strings,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    saved = await Navigator.of(context).push<FoodItem>(
                      MaterialPageRoute(
                        builder: (_) => FoodItemFormScreen(prefill: prefill),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return () => saved;
  }

  testWidgets('remembered scan pre-fills the form and saves the barcode', (
    tester,
  ) async {
    final saved = await pumpFormAndSave(
      tester,
      const BarcodePrefill(
        barcode: '8934563138168',
        source: BarcodePrefillSource.memory,
        name: 'Sữa tươi',
        unit: 'Lít',
        zone: StorageZone.fridge,
        suggestedShelfDays: 10,
      ),
    );

    expect(find.text('Sữa tươi'), findsOneWidget);
    expect(find.text('Mã vạch: 8934563138168'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('scan-prefill-banner')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('food-save-button')));
    await tester.pumpAndSettle();
    expect(saved()?.name, 'Sữa tươi');
    expect(saved()?.unit, 'Lít');
    expect(saved()?.barcode, '8934563138168');
  });

  testWidgets('unknown scan still opens the form with the code recorded', (
    tester,
  ) async {
    final saved = await pumpFormAndSave(
      tester,
      const BarcodePrefill(
        barcode: '0000000000000',
        source: BarcodePrefillSource.unknown,
      ),
    );

    expect(find.text('Mã vạch: 0000000000000'), findsOneWidget);
    expect(
      find.text(
        'Chưa có thông tin cho mã này — bạn tự nhập tên món nhé.',
      ),
      findsOneWidget,
    );

    // Manual naming is never blocked.
    await tester.enterText(
      find.byKey(const ValueKey('food-name-field')),
      'Món lạ',
    );
    await tester.tap(find.byKey(const ValueKey('food-save-button')));
    await tester.pumpAndSettle();
    expect(saved()?.name, 'Món lạ');
    expect(saved()?.barcode, '0000000000000');
  });
}
