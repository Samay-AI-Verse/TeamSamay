class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://hackfusion-4.onrender.com/api/v1',
  );

  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '764997935146-rh9i9c27ti300jr1vgvop5reuqhurvcc.apps.googleusercontent.com',
  );
}
