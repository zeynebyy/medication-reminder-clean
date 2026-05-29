// Application constants and configuration.

class AppConfig {
  // API Configuration
  static const String apiBaseUrl =
      'https://actually-believes-withdrawal-href.trycloudflare.com/api/v1';

  // App Information
  static const String appName = 'Ilac Hatirlatici';
  static const String appVersion = '1.0.0';
  static const String defaultTimezone = 'Europe/Istanbul';

  // Storage Keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userIdKey = 'user_id';
  static const String userEmailKey = 'user_email';

  // Database
  static const String databaseName = 'medication_reminder.db';
  static const int databaseVersion = 1;

  // Notification Channels
  static const String notificationChannelId = 'medication_reminders';
  static const String notificationChannelName = 'Ilac Hatirlatmalari';
  static const String notificationChannelDescription =
      'Ilac alma zamanlarinizi hatirlatir';

  // Pagination
  static const int defaultPageSize = 20;

  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
