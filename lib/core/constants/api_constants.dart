class ApiConstants {
  static const String baseUrl = 'https://vundelukengu.pythonanywhere.com';

  // Auth endpoints
  static const String login = '/api/v1/auth/login';
  static const String logout = '/api/v1/auth/logout';

  // Client endpoints
  static const String summary = '/api/v1/client/summary';
  static const String history = '/api/v1/client/history';
  static const String prediction = '/api/v1/client/prediction';
  static const String profile = '/api/v1/client/profile';
  static const String profileUpdate = '/api/v1/client/profile/update';
  static const String meterUpdate = '/api/v1/client/meter/update';
  static const String notifications = '/api/v1/client/notifications';
  static const String notificationsRead = '/api/v1/client/notifications/read';
}
