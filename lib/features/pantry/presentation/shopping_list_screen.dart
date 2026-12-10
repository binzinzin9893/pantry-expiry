import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_strings.dart';
import '../application/pantry_controller.dart';
import '../application/shopping_list_controller.dart';
import '../domain/food_item.dart';
import '../domain/shopping_item.dart';

/// Shopping list: manual entries plus restock suggestions derived from the
/// pantry (used-up and expired items), with purchased check-off and
/// swipe-to-delete.
class ShoppingListScreen extends StatelessWidget {
  const ShoppingListScreen({
    super.key,
    required this.controller,
    required this.pantryController,
  });

  final ShoppingListController controller;
  final PantryController pantryController;

  Future<void> _addManually(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddShoppingItemDialog(),
    );
    if (name != null && name.trim().isNotEmpty) {
      await controller.addManual(name: name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.strings.t('shopping_title'))),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('shopping-add-button'),
        heroTag: 'shopping-add-fab',
        tooltip: context.strings.t('shopping_add'),
        onPressed: () => unawaited(_addManually(context)),
        child: const Icon(Icons.add_shopping_cart_outlined),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([controller, pantryController]),
        builder: (context, _) {
          if (!controller.isLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.loadError != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(context.strings.t('load_error_shopping')),
              ),
            );
          }

          final suggestions = controller.suggestions(
            pantryController.allItems,
          );
          final entries = controller.items;

          if (suggestions.isEmpty && entries.isEmpty) {
            return const _EmptyShoppingState();
          }

          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              if (suggestions.isNotEmpty) ...[
                _SectionHeader(context.strings.t('shopping_suggestions')),
                for (final item in suggestions)
                  _SuggestionTile(
                    item: item,
                    onAdd: () =>
                        unawaited(controller.addFromFoodItem(item)),
                  ),
                const Divider(),
              ],
              if (entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(context.strings.t('shopping_empty')),
                )
              else
                for (final entry in entries)
                  Dismissible(
                    key: ValueKey('shopping-dismiss-${entry.id}'),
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
                    onDismissed: (_) =>
                        unawaited(controller.removeItem(entry.id)),
                    child: _ShoppingTile(
                      entry: entry,
                      onChanged: (purchased) => unawaited(
                        controller.setPurchased(entry.id, purchased ?? false),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

/// Manual-entry dialog. Owns its [TextEditingController] so the controller
/// is disposed by the framework when the dialog leaves the tree — disposing
/// it right after `showDialog` returns races the exit animation and throws
/// "used after being disposed".
class _AddShoppingItemDialog extends StatefulWidget {
  const _AddShoppingItemDialog();

  @override
  State<_AddShoppingItemDialog> createState() => _AddShoppingItemDialogState();
}

class _AddShoppingItemDialogState extends State<_AddShoppingItemDialog> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return AlertDialog(
      title: Text(strings.t('shopping_add')),
      content: TextField(
        key: const ValueKey('shopping-name-field'),
        controller: _nameController,
        autofocus: true,
        decoration: InputDecoration(labelText: strings.t('field_name')),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.t('btn_cancel')),
        ),
        FilledButton(
          key: const ValueKey('shopping-add-confirm'),
          onPressed: () => Navigator.of(context).pop(_nameController.text),
          child: Text(strings.t('btn_add')),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({required this.item, required this.onAdd});

  final FoodItem item;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final reason = item.state == FoodItemState.usedUp
        ? context.strings.t('suggestion_used_up')
        : context.strings.t('suggestion_expired');
    return ListTile(
      leading: const Icon(Icons.lightbulb_outline),
      title: Text(item.name),
      subtitle: Text(reason),
      trailing: IconButton(
        key: ValueKey('suggestion-add-${item.id}'),
        tooltip: context.strings.t('shopping_add'),
        icon: const Icon(Icons.add_circle_outline),
        onPressed: onAdd,
      ),
    );
  }
}

class _ShoppingTile extends StatelessWidget {
  const _ShoppingTile({required this.entry, required this.onChanged});

  final ShoppingItem entry;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CheckboxListTile(
      value: entry.isPurchased,
      onChanged: onChanged,
      title: Text(
        entry.name,
        style: entry.isPurchased
            ? TextStyle(
                decoration: TextDecoration.lineThrough,
                color: theme.colorScheme.onSurfaceVariant,
              )
            : null,
      ),
      subtitle: Text(
        '${_formatQuantity(entry.quantity)} ${entry.unit}',
      ),
    );
  }
}

class _EmptyShoppingState extends StatelessWidget {
  const _EmptyShoppingState();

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
              Icons.shopping_cart_outlined,
              size: 72,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              context.strings.t('shopping_empty'),
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

String _formatQuantity(double quantity) {
  if (quantity == quantity.roundToDouble()) {
    return quantity.toInt().toString();
  }
  return quantity.toString();
}
