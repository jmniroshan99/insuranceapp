class AppConfig {
  static const String appName = 'InsureDrive';
  static const int reminderDays = 10;
  static const bool demoMode = false;

  // This project uses a Supabase publishable key. Publishable keys are intended
  // for client applications and are protected by PostgreSQL Row Level Security.
  // Both values can still be overridden at build/run time with --dart-define.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ssykwhwnujxkzokpdeey.supabase.co',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_EPRo-_t1X4Kmmowi3qYyiw_1tpfMBs6',
  );

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
