/// Premium capabilities that a feature can ask the paywall layer about.
enum PremiumFeature {
  unlimitedItems,
  multipleHouseholds,
  advancedReports,
  printableLabels,
}

/// Entitlement boundary. Store billing will implement this later; feature
/// code should never talk to a billing SDK directly.
abstract interface class PaywallGate {
  bool get isProUnlocked;

  bool canUse(PremiumFeature feature);
}

/// Free-tier gate used by the scaffold. No payment provider is connected.
class FreeTierPaywallGate implements PaywallGate {
  const FreeTierPaywallGate();

  @override
  bool get isProUnlocked => false;

  @override
  bool canUse(PremiumFeature feature) => false;
}
