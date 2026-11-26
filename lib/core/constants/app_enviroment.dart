class AppEnviroment {
  static const missingConfigMessage =
      'Faltan SUPABASE_URL / SUPABASE_ANON_KEY.\n\n'
      'Corre la app con:\n'
      'fvm flutter run -d web-server --no-web-resources-cdn '
      '--dart-define-from-file=env/dev.json\n\n'
      '(en VS Code: config "oftal dev").';

  /// Sin respaldo a propósito: nunca se conecta a una base que no se eligió.
  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  // Get from build-time environment variables (MOST SECURE)
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment('SUPABASE_ANON_KEY');
}
