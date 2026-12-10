import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/paywall/local_entitlement_gate.dart';
import 'package:pantry_expiry/core/paywall/paywall_gate.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';

void main() {
  test('starts locked and reports every premium feature as unavailable', () async {
    final gate = LocalEntitlementGate(InMemoryLocalStore());
    await gate.load();

    expect(gate.isProUnlocked, isFalse);
    for (final feature in PremiumFeature.values) {
      expect(gate.canUse(feature), isFalse);
    }
  });

  test('the Pro flag survives a restart (new gate, same store)', () async {
    final store = InMemoryLocalStore();

    final firstRun = LocalEntitlementGate(store);
    await firstRun.load();
    await firstRun.setProUnlocked(true);

    final secondRun = LocalEntitlementGate(store);
    await secondRun.load();

    expect(secondRun.isProUnlocked, isTrue);
    expect(secondRun.canUse(PremiumFeature.unlimitedItems), isTrue);

    await secondRun.setProUnlocked(false);
    final thirdRun = LocalEntitlementGate(store);
    await thirdRun.load();
    expect(thirdRun.isProUnlocked, isFalse);
  });
}
