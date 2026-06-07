class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ptxxulpiunfnivmfmgri.supabase.co',
  );
  static const anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InB0eHh1bHBpdW5mbml2bWZtZ3JpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzk4NjI3NzMsImV4cCI6MjA5NTQzODc3M30.eqqNQ6x6asKArGG0Xg0Re-5l82_o1D2jXjCCHT7N9hg',);
  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
