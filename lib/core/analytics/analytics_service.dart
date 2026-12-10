import 'dart:developer' as developer;

/// Analytics boundary for the shared app scaffold.
///
/// The scaffold ships with a no-op implementation so product code can mark
/// important events before a real analytics provider is selected.
abstract interface class AnalyticsService {
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const {},
  });
}

class NoOpAnalyticsService implements AnalyticsService {
  const NoOpAnalyticsService();

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const {},
  }) async {
    developer.log(
      'Analytics event (no-op): $name $parameters',
      name: 'PantryExpiry.Analytics',
    );
  }
}
