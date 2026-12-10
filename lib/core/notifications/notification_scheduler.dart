import 'dart:developer' as developer;

/// A notification request expressed without feature-specific model types.
class ExpiryReminderRequest {
  const ExpiryReminderRequest({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime scheduledAt;
}

/// Platform-neutral notification boundary shared by future apps.
///
/// Feature code maps its own domain objects to [ExpiryReminderRequest]; the
/// production implementation will own platform channels and permissions.
abstract interface class NotificationScheduler {
  /// One-time setup (plugin initialisation, timezone, channels). Safe to
  /// call more than once; implementations make it idempotent.
  Future<void> initialize();

  /// Asks the platform for notification permission. Returns whether
  /// notifications are allowed afterwards, as far as the platform reports
  /// it. Called contextually (for example when the first reminder is about
  /// to be scheduled), not at cold start.
  Future<bool> requestPermissions();

  Future<void> schedule(ExpiryReminderRequest request);

  Future<void> cancel(String id);
}

/// Scheduler used until the platform notification adapter is connected.
class NoOpNotificationScheduler implements NotificationScheduler {
  const NoOpNotificationScheduler();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> schedule(ExpiryReminderRequest request) async {
    developer.log(
      'Notification not scheduled (scaffold no-op): ${request.id} '
      'at ${request.scheduledAt.toIso8601String()}',
      name: 'PantryExpiry.Notifications',
    );
  }

  @override
  Future<void> cancel(String id) async {
    developer.log(
      'Notification cancel ignored (scaffold no-op): $id',
      name: 'PantryExpiry.Notifications',
    );
  }
}
