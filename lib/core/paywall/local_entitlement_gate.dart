import 'dart:convert';

import '../storage/local_store.dart';
import 'paywall_gate.dart';

/// [PaywallGate] backed by a locally stored Pro flag.
///
/// This exists to develop and test the Free/Pro flows (item limit, paywall
/// sheet, feature unlocks) BEFORE store billing exists. There is no payment
/// behind it: [setProUnlocked] simply flips the persisted flag. When store
/// billing is connected (after the developer accounts exist), a billing
/// implementation of [PaywallGate] replaces this class and the local unlock
/// path must be removed from release builds.
class LocalEntitlementGate implements PaywallGate {
  LocalEntitlementGate(
    this._store, {
    this.storageKey = 'core.entitlements.v1',
  });

  final LocalStore _store;
  final String storageKey;

  bool _isPro = false;

  @override
  bool get isProUnlocked => _isPro;

  @override
  bool canUse(PremiumFeature feature) => _isPro;

  /// Reads the persisted flag. Call once at startup; the getters are
  /// synchronous afterwards.
  Future<void> load() async {
    final raw = await _store.read(storageKey);
    if (raw == null || raw.isEmpty) {
      _isPro = false;
      return;
    }
    final decoded = jsonDecode(raw);
    _isPro = decoded is Map && decoded['isPro'] == true;
  }

  /// Persists the Pro flag (local testing only — see class doc).
  Future<void> setProUnlocked(bool value) async {
    _isPro = value;
    await _store.write(storageKey, jsonEncode({'isPro': value}));
  }
}
