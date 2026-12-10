import '../i18n/app_strings.dart';

/// Localized notification copy, resolved from the `notifications` section
/// of the bundled ui-strings catalogue (Muse 9, ui-strings v1).
///
/// The catalogue ships dedicated title/body pairs for the standard
/// reminder offsets (7/3/1 days before expiry, plus the expiry day
/// itself) and a permission-priming pair. Every lookup returns null when
/// no catalogue is loaded or the key is missing, and callers fall back
/// to the previous hard-coded English copy — a catalogue gap degrades
/// the wording, never the reminder itself.
class NotificationCopy {
  const NotificationCopy([this.strings]);

  /// Active string catalogue, or null when none has been loaded yet.
  final AppStrings? strings;

  static const Map<int, String> _prefixByOffsetDays = {
    7: 'notif_7d',
    3: 'notif_3d',
    1: 'notif_1d',
    0: 'notif_expired',
  };

  String? _lookup(String key, {Map<String, String> args = const {}}) {
    final catalogue = strings;
    if (catalogue == null || !catalogue.has(key)) {
      return null;
    }
    return catalogue.t(key, args: args);
  }

  /// Catalogue title for a reminder firing [offsetDays] before expiry,
  /// or null when the offset has no dedicated copy (custom offsets).
  String? titleFor(int offsetDays) {
    final prefix = _prefixByOffsetDays[offsetDays];
    return prefix == null ? null : _lookup('${prefix}_title');
  }

  /// Catalogue body for the same reminder, with `{item}` filled in.
  String? bodyFor(int offsetDays, String itemName) {
    final prefix = _prefixByOffsetDays[offsetDays];
    return prefix == null
        ? null
        : _lookup('${prefix}_body', args: {'item': itemName});
  }

  /// Permission-priming copy (shown ahead of the platform prompt in a
  /// future priming UI; resolved here so it follows the same language).
  String? get permissionTitle => _lookup('notif_permission_title');
  String? get permissionBody => _lookup('notif_permission_body');

  /// Title for offsets without dedicated copy: the app name, localized
  /// through the catalogue like everything else.
  String? get genericTitle => _lookup('app_name');

  /// Generic body for a custom offset (anything other than 7/3/1/0 with
  /// dedicated copy), from the `notif_generic_*` keys. Returns null when
  /// no catalogue is loaded or the offset is negative, leaving the
  /// caller's last-resort fallback in charge.
  String? genericBodyFor(int offsetDays, String itemName) {
    if (offsetDays == 0) {
      return _lookup('notif_generic_today', args: {'item': itemName});
    }
    if (offsetDays == 1) {
      return _lookup('notif_generic_tomorrow', args: {'item': itemName});
    }
    if (offsetDays > 1) {
      return _lookup(
        'notif_generic_days',
        args: {'item': itemName, 'n': '$offsetDays'},
      );
    }
    return null;
  }
}
