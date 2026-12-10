import 'package:material_ui/material_ui.dart';

import '../i18n/app_strings.dart';
import 'paywall_gate.dart';

/// Paywall surface for the shared scaffold.
///
/// It explains the Pro boundary but has no purchase action because store
/// billing is not connected yet. While the app runs on the local
/// entitlement gate, [onUnlockForTesting] can be supplied to exercise the
/// unlock flow end to end; it must not be wired in store builds.
class PaywallSheet extends StatelessWidget {
  const PaywallSheet({
    super.key,
    required this.title,
    required this.gate,
    this.onUnlockForTesting,
  });

  final String title;
  final PaywallGate gate;

  /// Local-flow testing hook (see [LocalEntitlementGate]). Null hides the
  /// testing unlock button entirely.
  final Future<void> Function()? onUnlockForTesting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.workspace_premium_outlined,
              size: 36,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              context.strings.t('paywall_subheadline'),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Unlimited items, multiple households, waste reports and '
              'printable labels will live behind this paywall. Payments are '
              'not connected yet.',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: null,
                child: Text(
                  gate.isProUnlocked ? 'Pro unlocked' : 'Coming soon',
                ),
              ),
            ),
            if (onUnlockForTesting != null && !gate.isProUnlocked) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const ValueKey('paywall-test-unlock'),
                  onPressed: () async {
                    await onUnlockForTesting!();
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text('Unlock Pro locally (testing only)'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
