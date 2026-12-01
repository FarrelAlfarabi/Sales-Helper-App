/// Build-time config, passed via --dart-define (never hardcoded, never
/// committed as a literal). The Supabase anon/publishable key is safe to
/// ship in a client build -- that's what it's for -- but it still
/// shouldn't be a hardcoded string in source control, since rotating it
/// later means grepping for a magic value instead of editing one place.
///
/// Run with, e.g.:
///   flutter run \
///     --dart-define=SUPABASE_URL=https://eucnjnsqmpwiwkupnxku.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=sb_publishable_dSGk6pG_mIv2wsMeGbu5Kw_JPWo0Ldl
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// TEMPORARY: when true the app signs in by itself and skips the login
  /// screen. Build with --dart-define=AUTO_LOGIN=true plus the two values
  /// below. Anyone with the URL gets into the app as that account, and the
  /// values are readable in the built JS, so use a low-privilege rep account.
  /// Leave AUTO_LOGIN unset (default false) to bring the login screen back.
  static const autoLogin = bool.fromEnvironment('AUTO_LOGIN');
  static const autoLoginEmail = String.fromEnvironment('AUTO_LOGIN_EMAIL');
  static const autoLoginPassword = String.fromEnvironment('AUTO_LOGIN_PASSWORD');

  /// DEMO: when true the app talks to an in-memory fake server (see
  /// core/demo/) instead of Supabase, with sample data in Indonesian. No
  /// network, no database, no real accounts. It signs in by itself as
  /// demo.admin@zonein.app unless AUTO_LOGIN_EMAIL names another sample user
  /// (tester@zonein.app is a sales rep). Build with --dart-define=DEMO_MODE=true.
  /// Leave it unset to use the real Supabase backend.
  static const demoMode = bool.fromEnvironment('DEMO_MODE');
}
