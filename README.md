# Pantry Expiry

Offline-first Flutter app for tracking food expiry dates across a fridge,
freezer and dry pantry. This is the first product built on the team's shared
app scaffold and is intended to validate that scaffold plus the release
pipeline before later apps reuse it.

## Implementation status (MVP code, 10/12/2026)

All five MVP slices are implemented, each landed with `flutter analyze`
clean and the full test suite green (58 tests):

| Slice | What landed |
|---|---|
| 1. Persistent storage | `FileLocalStore` (core): one JSON file per key in the app documents directory, atomic write via temp file + rename. Data survives process death and restarts; restart behaviour is covered by tests against a real on-disk temp directory. |
| 2. Add / edit / delete | Full `FoodItem` model per SPEC section 7.1; add/edit form (name, zone, expiry date picker, quantity, unit, note, reminders toggle) with pure, unit-tested validation rules; quick-pick from a bundled catalogue of 40 common foods with estimated shelf lives; swipe-to-delete with a real Undo (SnackBar action + store-level restore at the original position, persisted). |
| 3. Expiry reminders | `flutter_local_notifications` adapter in core; pure `ReminderPlanner` (7/3/1 days before expiry at 09:00, future moments only, active + reminder-enabled items only); `ReminderSyncService` re-derives the whole schedule on every data change and cancels by persisted keys, so edits, deletes, used-up/discarded changes and restarts stay consistent. |
| 4. Shopping list | `ShoppingItem` model + repository + controller; manual add, purchased check-off, swipe delete; restock suggestions from used-up and expired pantry items; marking an item used up offers "Add to shopping list" in the same flow. |
| 5. Free / Pro gate (local) | Free tier capped at 50 actively stored items; hitting the cap shows the paywall sheet and stores nothing. `LocalEntitlementGate` persists a local Pro flag so the whole flow can be exercised end to end. **No store billing is connected** — see the warning below. |

Not built yet (out of scope for these slices, tracked in SPEC): onboarding
screens, item detail screen, search/filter UI, settings screen, item photos,
Vietnamese UI localisation, store billing, cloud sync, family sharing.

## Warning: local Pro unlock is a testing hook

The paywall sheet shows an "Unlock Pro locally (testing only)" button while
the app is composed with `LocalEntitlementGate`. It flips a persisted flag —
there is no payment behind it. Before any store build, the app must be
composed with a real billing-backed `PaywallGate` and this unlock path
removed. The flag lives under the `core.entitlements.v1` storage key.

## Core / feature boundary

```text
lib/
  core/       Reusable building blocks. Must not import feature code.
    analytics/    Analytics interface + no-op/log implementation.
    notifications/ Notification interface + no-op scheduler +
                   flutter_local_notifications adapter.
    paywall/      Entitlement interface, free-tier gate, local
                  entitlement gate (testing), paywall sheet.
    storage/      Local key/value storage contract + in-memory and
                  file-backed adapters.
    theme/        Shared light/dark themes.
  features/
    pantry/   Pantry Expiry-only code.
      domain/       FoodItem, templates, form rules, reminder planner and
                    sync service, shopping list model and repositories.
      application/  PantryController and ShoppingListController.
      presentation/ Home shell (Pantry / Shopping tabs), list, form and
                    shopping screens.
assets/
  templates/food_templates.json   Quick-pick catalogue. Replacing this one
                                  data file replaces the catalogue; shelf
                                  lives in it are estimates, always shown
                                  as such and editable by the user.
```

Rules:

1. `lib/core/**` must not depend on `lib/features/**` (checked after every
   slice).
2. Feature code may depend on core interfaces, not billing/analytics SDKs.
3. Product-specific rules (for example, the 3-day and 7-day expiry warning
   thresholds) belong in the feature domain, not in core.
4. A new app should copy `lib/core/` and replace `lib/features/pantry/` with
   its own feature folder.

## Run and verify

From the workspace root:

```bash
../../toolchain/flutter/bin/flutter analyze
../../toolchain/flutter/bin/flutter test
```

From this project directory, if Flutter is on `PATH`:

```bash
flutter analyze
flutter test
```

## Not yet verified on a real device

The build sandbox has no device, emulator or Android SDK, so the following
are implemented strictly per the `flutter_local_notifications` v23 docs but
have NOT been exercised on hardware. Verify all of them at the first real
device build before drawing conclusions:

- Notification permission prompts (Android 13+ `POST_NOTIFICATIONS`, iOS
  alert/badge/sound) and the exact-alarm permission flow on Android 14+.
- Actual delivery of scheduled reminders at 09:00 local time, including the
  inexact-mode fallback when exact alarms are not granted.
- Reminder restoration after device reboot (boot receiver is declared in
  `AndroidManifest.xml`) and after app updates.
- Local timezone detection via `flutter_timezone`; if it fails, the adapter
  falls back to UTC and reminders fire at 09:00 UTC instead of 09:00 local.
- iOS foreground notification presentation (no `UNUserNotificationCenter`
  delegate customisation has been added).
- The Android build itself: desugaring is enabled and
  `desugar_jdk_libs:2.1.4` is declared per the plugin docs, and
  `compileSdk` follows `flutter.compileSdkVersion` (the plugin asks for
  compileSdk 37+ — confirm at first build). No iOS build has been attempted;
  per team plan it will go through macOS cloud CI.
- `path_provider` documents-directory behaviour on real iOS/Android.

See `SPEC.md` for the MVP product specification, acceptance criteria and
the decisions still open with the product owner (section 12).
