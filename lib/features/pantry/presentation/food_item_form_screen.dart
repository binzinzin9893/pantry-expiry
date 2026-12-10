import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_strings.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../domain/barcode_prefill.dart';
import '../domain/food_item.dart';
import '../domain/food_item_form_rules.dart';
import '../domain/food_template.dart';
import 'barcode_scan_screen.dart';

/// Add/edit form for a [FoodItem].
///
/// Pops with the built [FoodItem] when the user saves, or with null when
/// cancelled. Creating builds a new item (new id, purchase date = today);
/// editing preserves identity, lifecycle state and audit fields of the
/// original item.
class FoodItemFormScreen extends StatefulWidget {
  const FoodItemFormScreen({
    super.key,
    this.initial,
    this.templates = const [],
    this.prefill,
    this.resolveBarcode,
  });

  /// Item being edited, or null when adding a new one.
  final FoodItem? initial;

  /// Barcode scan result used to pre-fill a new item, when the user
  /// arrived here by scanning. Ignored while editing.
  final BarcodePrefill? prefill;

  /// Enables the in-form scan button when provided.
  final BarcodeResolver? resolveBarcode;

  /// Quick-pick templates loaded from the bundled catalogue.
  final List<FoodTemplate> templates;

  bool get isEditing => initial != null;

  @override
  State<FoodItemFormScreen> createState() => _FoodItemFormScreenState();
}

class _FoodItemFormScreenState extends State<FoodItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitController;
  late final TextEditingController _noteController;
  late StorageZone _zone;
  late DateTime _expiryDate;
  late bool _remindersEnabled;
  FoodTemplate? _appliedTemplate;
  String? _barcode;
  BarcodePrefillSource? _prefillSource;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final prefill = initial == null ? widget.prefill : null;
    _nameController = TextEditingController(
      text: initial?.name ?? prefill?.name ?? '',
    );
    _quantityController = TextEditingController(
      text: _formatQuantity(initial?.quantity ?? 1),
    );
    _unitController = TextEditingController(
      text: initial?.unit ?? prefill?.unit ?? 'item',
    );
    _noteController = TextEditingController(text: initial?.note ?? '');
    _zone = initial?.zone ?? prefill?.zone ?? StorageZone.fridge;
    _expiryDate =
        initial?.expiryDate ??
        DateTime.now().add(Duration(days: prefill?.suggestedShelfDays ?? 7));
    _remindersEnabled = initial?.remindersEnabled ?? true;
    _barcode = initial?.barcode ?? prefill?.barcode;
    _prefillSource = prefill?.source;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _applyTemplate(FoodTemplate template) {
    final suggested = template.unitsForLanguage(
      english: context.strings.language == AppLanguage.en,
    );
    setState(() {
      _appliedTemplate = template;
      _nameController.text = template.name;
      // Pre-fill the unit with the template's first suggested unit
      // (milk -> ml, chicken pieces -> miếng) instead of the generic
      // fallback; the user can still pick a chip or type freely.
      _unitController.text = suggested.isNotEmpty
          ? suggested.first
          : template.unit;
      _zone = template.zone;
      _expiryDate = template.suggestedExpiry();
    });
  }

  Future<void> _pickTemplate() async {
    final strings = context.strings;
    final picked = await showDialog<FoodTemplate>(
      context: context,
      builder: (dialogContext) {
        return SimpleDialog(
          title: Text(strings.t('preset_title')),
          children: [
            for (final template in widget.templates)
              SimpleDialogOption(
                onPressed: () => Navigator.of(dialogContext).pop(template),
                child: Text(
                  '${template.name} • '
                  '${_zoneLabel(strings, template.zone)} • '
                  '${strings.t('preset_days_count', args: {'n': '${template.suggestedDays}'})}',
                ),
              ),
          ],
        );
      },
    );
    if (picked != null) {
      _applyTemplate(picked);
    }
  }

  Future<void> _scanBarcode() async {
    final resolve = widget.resolveBarcode;
    if (resolve == null) {
      return;
    }
    if (!barcodeScanningSupported) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.strings.t('scan_not_supported_desktop')),
        ),
      );
      return;
    }
    final prefill = await Navigator.of(context).push<BarcodePrefill>(
      MaterialPageRoute(
        builder: (_) => BarcodeScanScreen(resolveBarcode: resolve),
      ),
    );
    if (prefill == null || !mounted) {
      return;
    }
    setState(() {
      _barcode = prefill.barcode;
      _prefillSource = prefill.source;
      if (prefill.name != null) {
        _nameController.text = prefill.name!;
      }
      if (prefill.unit != null) {
        _unitController.text = prefill.unit!;
      }
      if (prefill.zone != null) {
        _zone = prefill.zone!;
      }
      if (prefill.suggestedShelfDays != null) {
        _expiryDate = DateTime.now().add(
          Duration(days: prefill.suggestedShelfDays!),
        );
      }
    });
  }

  Future<void> _pickExpiryDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 10),
    );
    if (picked != null) {
      setState(() => _expiryDate = picked);
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final now = DateTime.now();
    final initial = widget.initial;
    final item = FoodItem(
      id: initial?.id ?? 'item-${now.microsecondsSinceEpoch}',
      name: _nameController.text,
      zone: _zone,
      expiryDate: _expiryDate,
      quantity: FoodItemFormRules.parseQuantity(_quantityController.text) ?? 1,
      unit: _unitController.text.trim().isEmpty
          ? 'item'
          : _unitController.text.trim(),
      purchaseDate: initial?.purchaseDate ?? now,
      openedDate: initial?.openedDate,
      photoLocalPath: initial?.photoLocalPath,
      barcode: _barcode,
      note: _noteController.text,
      state: initial?.state ?? FoodItemState.active,
      reminderOffsetsDays: initial?.reminderOffsetsDays ?? const [7, 3, 1],
      remindersEnabled: _remindersEnabled,
      createdAt: initial?.createdAt ?? now,
      updatedAt: now,
    );
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? strings.t('edit_title') : strings.t('add_title'),
        ),
        actions: [
          TextButton(onPressed: _save, child: Text(strings.t('btn_save'))),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.resolveBarcode != null)
              OutlinedButton.icon(
                key: const ValueKey('form-scan-button'),
                onPressed: _scanBarcode,
                icon: const Icon(Icons.qr_code_scanner_outlined),
                label: Text(strings.t('scan_title')),
              ),
            if (_prefillSource != null) ...[
              const SizedBox(height: 8),
              Text(
                strings.t(switch (_prefillSource!) {
                  BarcodePrefillSource.memory => 'scan_remembered',
                  BarcodePrefillSource.openFoodFacts => 'scan_found_online',
                  BarcodePrefillSource.unknown => 'scan_not_found',
                }),
                key: const ValueKey('scan-prefill-banner'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (_barcode != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.barcode_reader, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    strings.t('scan_barcode_label', args: {'code': _barcode!}),
                    key: const ValueKey('form-barcode-value'),
                  ),
                ],
              ),
            ],
            if (widget.resolveBarcode != null ||
                _prefillSource != null ||
                _barcode != null)
              const SizedBox(height: 16),
            if (widget.templates.isNotEmpty)
              OutlinedButton.icon(
                key: const ValueKey('template-picker-button'),
                onPressed: _pickTemplate,
                icon: const Icon(Icons.list_alt_outlined),
                label: Text(strings.t('preset_title')),
              ),
            if (_appliedTemplate != null) ...[
              const SizedBox(height: 8),
              Text(
                strings.t(
                  'preset_suggestion',
                  args: {
                    'date': _formatDate(
                      _appliedTemplate!.suggestedExpiry(),
                      strings.language,
                    ),
                  },
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('food-name-field'),
              controller: _nameController,
              decoration: InputDecoration(
                labelText: strings.t('field_name'),
                hintText: strings.t('field_name_placeholder'),
                border: const OutlineInputBorder(),
              ),
              validator: (value) =>
                  FoodItemFormRules.validateName(value) == null
                  ? null
                  : strings.t('field_name_required'),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            Text(
              strings.t('field_zone'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            SegmentedButton<StorageZone>(
              segments: [
                for (final zone in StorageZone.values)
                  ButtonSegment(
                    value: zone,
                    label: Text(_zoneLabel(strings, zone)),
                  ),
              ],
              selected: {_zone},
              onSelectionChanged: (selection) {
                setState(() => _zone = selection.single);
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(strings.t('field_expiry')),
              subtitle: Text(_formatDate(_expiryDate, strings.language)),
              trailing: const Icon(Icons.calendar_month_outlined),
              onTap: _pickExpiryDate,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    key: const ValueKey('food-quantity-field'),
                    controller: _quantityController,
                    decoration: InputDecoration(
                      labelText: strings.t('field_quantity'),
                      border: const OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) =>
                        FoodItemFormRules.validateQuantity(value) == null
                        ? null
                        : strings.t('field_quantity_invalid'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    key: const ValueKey('food-unit-field'),
                    controller: _unitController,
                    decoration: InputDecoration(
                      labelText: strings.t('field_unit'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Quick-pick unit chips: the matched template's units for
            // the current name, or the common set when nothing matches.
            // The unit already in the field (e.g. a custom unit of the
            // item being edited) is always kept as a chip so editing
            // never silently drops it. Rebuilt from the controllers so
            // suggestions follow typing without touching the text.
            ListenableBuilder(
              listenable: Listenable.merge([_nameController, _unitController]),
              builder: (context, _) {
                final current = _unitController.text.trim();
                final suggestions = UnitSuggestions.forName(
                  _nameController.text,
                  widget.templates,
                  english: strings.language == AppLanguage.en,
                );
                final chips = [
                  if (current.isNotEmpty && !suggestions.contains(current))
                    current,
                  ...suggestions,
                ];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.t('unit_suggestions'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final unit in chips)
                          ChoiceChip(
                            key: ValueKey('unit-chip-$unit'),
                            label: Text(unit),
                            selected: current == unit,
                            onSelected: (_) {
                              _unitController.value = TextEditingValue(
                                text: unit,
                                selection: TextSelection.collapsed(
                                  offset: unit.length,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('food-note-field'),
              controller: _noteController,
              decoration: InputDecoration(
                labelText: strings.t('field_note'),
                border: const OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(strings.t('reminder_label')),
              subtitle: Text(strings.t('reminder_days')),
              value: _remindersEnabled,
              onChanged: (value) => setState(() => _remindersEnabled = value),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('food-save-button'),
              onPressed: _save,
              child: Text(
                widget.isEditing
                    ? strings.t('btn_save')
                    : strings.t('add_title'),
              ),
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

String _zoneLabel(AppStrings strings, StorageZone zone) {
  return switch (zone) {
    StorageZone.fridge => strings.t('zone_fridge'),
    StorageZone.freezer => strings.t('zone_freezer'),
    StorageZone.dryPantry => strings.t('zone_pantry'),
  };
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
