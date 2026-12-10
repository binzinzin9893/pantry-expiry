import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/analytics/analytics_service.dart';
import '../../../core/i18n/app_strings.dart';
import '../../../core/paywall/paywall_gate.dart';
import '../../../core/paywall/paywall_sheet.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../application/pantry_controller.dart';
import '../data/open_food_facts_client.dart';
import '../domain/barcode_prefill.dart';
import '../domain/food_item.dart';
import '../domain/food_template.dart';
import 'barcode_scan_screen.dart';
import 'food_item_form_screen.dart';

/// "Use first" list: active items sorted by expiry date.
///
/// Deleting (swipe or menu) always offers Undo in a SnackBar; the item is
/// restored at its previous position through [PantryController.restoreItem].
class PantryListScreen extends StatefulWidget {
  const PantryListScreen({
    super.key,
    required this.controller,
    this.analyticsService = const NoOpAnalyticsService(),
    this.paywallGate = const FreeTierPaywallGate(),
    this.onItemUsedUp,
    this.onUnlockProForTesting,
    this.onToggleLanguage,
    this.openFoodFactsClient,
  });

  final PantryController controller;
  final AnalyticsService analyticsService;
  final PaywallGate paywallGate;

  /// Switches the UI language (VI <-> EN).
  final VoidCallback? onToggleLanguage;

  /// Local-entitlement testing hook forwarded to the paywall sheet.
  final Future<void> Function()? onUnlockProForTesting;

  /// Called after an item is marked used up, so the shell can offer to add
  /// it to the shopping list.
  final void Function(BuildContext context, FoodItem item)? onItemUsedUp;

  /// Online product lookup for unknown barcodes. Test seam; production
  /// creates a real client. Local barcode memory is always checked first
  /// and works fully offline.
  final OpenFoodFactsClient? openFoodFactsClient;

  @override
  State<PantryListScreen> createState() => _PantryListScreenState();
}

class _PantryListScreenState extends State<PantryListScreen> {
  List<FoodTemplate> _templates = const [];
  late final OpenFoodFactsClient _offClient =
      widget.openFoodFactsClient ?? OpenFoodFactsClient();

  @override
  void initState() {
    super.initState();
    unawaited(widget.analyticsService.logEvent('pantry_list_opened'));
    unawaited(_loadTemplates());
  }

  Future<void> _loadTemplates() async {
    try {
      final templates = await FoodTemplateCatalog.load();
      if (mounted) {
        setState(() => _templates = templates);
      }
    } catch (_) {
      // Templates are an accelerator, not a requirement: manual entry keeps
      // working when the catalogue cannot be read.
    }
  }

  void _showPaywall() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => PaywallSheet(
        title: context.strings.t('paywall_headline'),
        gate: widget.paywallGate,
        onUnlockForTesting: widget.onUnlockProForTesting,
      ),
    );
  }

  /// Barcode resolution order: the user's own history first (offline),
  /// then Open Food Facts when online, then an unknown prefill the user
  /// names by hand. Never throws, never blocks manual entry.
  Future<BarcodePrefill> _resolveBarcode(String code) async {
    final remembered = findItemByBarcode(widget.controller.allItems, code);
    if (remembered != null) {
      return BarcodePrefill.fromItem(remembered);
    }
    final product = await _offClient.lookup(
      code,
      preferVietnamese: context.strings.language == AppLanguage.vi,
    );
    if (product != null) {
      return BarcodePrefill(
        barcode: code,
        source: BarcodePrefillSource.openFoodFacts,
        name: product.displayName,
      );
    }
    return BarcodePrefill(barcode: code, source: BarcodePrefillSource.unknown);
  }

  Future<void> _scanAndAdd() async {
    if (!barcodeScanningSupported) {
      // No mobile_scanner implementation on Windows/Linux: explain in
      // the current language instead of opening a dead camera screen.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.strings.t('scan_not_supported_desktop')),
        ),
      );
      return;
    }
    final prefill = await Navigator.of(context).push<BarcodePrefill>(
      MaterialPageRoute(
        builder: (_) => BarcodeScanScreen(resolveBarcode: _resolveBarcode),
      ),
    );
    if (prefill == null || !mounted) {
      return;
    }
    await _addItem(prefill: prefill);
  }

  Future<void> _addItem({BarcodePrefill? prefill}) async {
    final created = await Navigator.of(context).push<FoodItem>(
      MaterialPageRoute(
        builder: (_) => FoodItemFormScreen(
          templates: _templates,
          prefill: prefill,
          resolveBarcode: _resolveBarcode,
        ),
      ),
    );
    if (created == null || !mounted) {
      return;
    }
    final outcome = await widget.controller.addItem(created);
    if (!mounted) {
      return;
    }
    if (outcome == AddItemOutcome.limitReached) {
      _showPaywall();
    } else {
      unawaited(widget.analyticsService.logEvent('food_item_added'));
    }
  }

  Future<void> _editItem(FoodItem item) async {
    final updated = await Navigator.of(context).push<FoodItem>(
      MaterialPageRoute(
        builder: (_) => FoodItemFormScreen(
          initial: item,
          templates: _templates,
          resolveBarcode: _resolveBarcode,
        ),
      ),
    );
    if (updated != null) {
      await widget.controller.updateItem(updated);
    }
  }

  Future<void> _deleteWithUndo(FoodItem item) async {
    final removed = await widget.controller.deleteItem(item.id);
    if (removed == null || !mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            context.strings.t('deleted_toast', args: {'item': item.name}),
          ),
          action: SnackBarAction(
            label: context.strings.t('btn_undo'),
            onPressed: () {
              unawaited(widget.controller.restoreItem(removed));
            },
          ),
        ),
      );
  }

  Future<void> _markUsedUp(FoodItem item) async {
    await widget.controller.markUsedUp(item.id);
    if (!mounted) {
      return;
    }
    final callback = widget.onItemUsedUp;
    if (callback != null) {
      callback(context, item);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.strings.t('used_up_toast', args: {'item': item.name}),
          ),
        ),
      );
    }
  }

  Future<void> _markDiscarded(FoodItem item) async {
    await widget.controller.markDiscarded(item.id);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.strings.t('discarded_toast', args: {'item': item.name}),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.strings.t('app_name')),
        actions: [
          IconButton(
            key: const ValueKey('scan-barcode-button'),
            tooltip: context.strings.t('scan_title'),
            onPressed: _scanAndAdd,
            icon: const Icon(Icons.qr_code_scanner_outlined),
          ),
          if (widget.onToggleLanguage != null)
            IconButton(
              key: const ValueKey('language-toggle-button'),
              tooltip: context.strings.language == AppLanguage.vi
                  ? context.strings.t('language_name_en')
                  : context.strings.t('language_name_vi'),
              onPressed: widget.onToggleLanguage,
              icon: const Icon(Icons.translate_outlined),
            ),
          IconButton(
            key: const ValueKey('paywall-button'),
            tooltip: context.strings.t('settings_pro'),
            onPressed: _showPaywall,
            icon: const Icon(Icons.workspace_premium_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('add-item-button'),
        heroTag: 'pantry-add-fab',
        tooltip: context.strings.t('add_title'),
        onPressed: _addItem,
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final controller = widget.controller;
          if (!controller.isLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.loadError != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(context.strings.t('load_error_pantry')),
              ),
            );
          }

          final items = controller.activeItems;
          if (items.isEmpty) {
            return const _EmptyPantryState();
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = items[index];
              return Dismissible(
                key: ValueKey('dismiss-${item.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Theme.of(context).colorScheme.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.onError,
                  ),
                ),
                onDismissed: (_) => unawaited(_deleteWithUndo(item)),
                child: _FoodItemTile(
                  item: item,
                  onTap: () => unawaited(_editItem(item)),
                  onEdit: () => unawaited(_editItem(item)),
                  onUsedUp: () => unawaited(_markUsedUp(item)),
                  onDiscard: () => unawaited(_markDiscarded(item)),
                  onDelete: () => unawaited(_deleteWithUndo(item)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _EmptyPantryState extends StatelessWidget {
  const _EmptyPantryState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.kitchen_outlined,
              size: 72,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              context.strings.t('empty_all'),
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

enum _ItemAction { edit, usedUp, discard, delete }

class _FoodItemTile extends StatelessWidget {
  const _FoodItemTile({
    required this.item,
    required this.onTap,
    required this.onEdit,
    required this.onUsedUp,
    required this.onDiscard,
    required this.onDelete,
  });

  final FoodItem item;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onUsedUp;
  final VoidCallback onDiscard;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final status = item.status();
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = switch (status) {
      ExpiryStatus.expired => colorScheme.error,
      ExpiryStatus.critical => colorScheme.error,
      ExpiryStatus.warning => colorScheme.tertiary,
      ExpiryStatus.safe => colorScheme.primary,
    };

    final strings = context.strings;

    return ListTile(
      leading: Icon(_zoneIcon(item.zone)),
      title: Text(item.name),
      subtitle: Text(
        '${_zoneLabel(strings, item.zone)} • '
        '${_formatQuantity(item.quantity)} '
        '${item.unit} • ${strings.t('field_expiry')}: '
        '${_formatDate(item.expiryDate, strings.language)}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Chip(
            label: Text(_statusText(strings, item)),
            side: BorderSide(color: statusColor),
          ),
          PopupMenuButton<_ItemAction>(
            tooltip: strings.t('item_actions'),
            onSelected: (action) {
              switch (action) {
                case _ItemAction.edit:
                  onEdit();
                case _ItemAction.usedUp:
                  onUsedUp();
                case _ItemAction.discard:
                  onDiscard();
                case _ItemAction.delete:
                  onDelete();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _ItemAction.edit,
                child: Text(context.strings.t('btn_edit')),
              ),
              PopupMenuItem(
                value: _ItemAction.usedUp,
                child: Text(context.strings.t('action_mark_used_up')),
              ),
              PopupMenuItem(
                value: _ItemAction.discard,
                child: Text(context.strings.t('action_discard')),
              ),
              PopupMenuItem(
                value: _ItemAction.delete,
                child: Text(context.strings.t('btn_delete')),
              ),
            ],
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

IconData _zoneIcon(StorageZone zone) {
  return switch (zone) {
    StorageZone.fridge => Icons.kitchen_outlined,
    StorageZone.freezer => Icons.ac_unit_outlined,
    StorageZone.dryPantry => Icons.inventory_2_outlined,
  };
}

String _formatQuantity(double quantity) {
  if (quantity == quantity.roundToDouble()) {
    return quantity.toInt().toString();
  }
  return quantity.toString();
}

String _zoneLabel(AppStrings strings, StorageZone zone) {
  return switch (zone) {
    StorageZone.fridge => strings.t('zone_fridge'),
    StorageZone.freezer => strings.t('zone_freezer'),
    StorageZone.dryPantry => strings.t('zone_pantry'),
  };
}

/// Countdown text for the status chip, from the catalogue's home keys.
String _statusText(AppStrings strings, FoodItem item) {
  final days = item.daysRemaining();
  if (days < 0) {
    return strings.t('expired_days_ago', args: {'n': '${-days}'});
  }
  if (days == 0) {
    return strings.t('expires_today');
  }
  if (days == 1) {
    return strings.t('expires_tomorrow');
  }
  return strings.t('days_left', args: {'n': '$days'});
}

String _formatDate(DateTime date, AppLanguage language) {
  if (language == AppLanguage.vi) {
    return '${date.day}/${date.month}/${date.year}';
  }
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}
