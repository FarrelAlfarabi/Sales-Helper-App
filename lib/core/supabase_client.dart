import 'package:supabase_flutter/supabase_flutter.dart';

import 'demo/demo_http_client.dart';
import 'env.dart';

// Re-exported so any file that imports this one for `supabase`/`initSupabase`
// also gets Supabase types (AuthException, FileOptions, etc.) without a
// separate import -- `import` isn't transitive in Dart, so without this an
// unresolved AuthException/FileOptions silently crashes the web compiler
// instead of giving a clean error (found via a real `flutter run` failure).
export 'package:supabase_flutter/supabase_flutter.dart';
export 'ui_utils.dart';

Future<void> initSupabase() async {
  if (Env.demoMode) {
    // Server palsu di memori. Alamatnya sengaja alamat situs ini sendiri, supaya
    // foto contoh (web/demo/*.jpg) bisa dimuat dari alamat "tanda tangan".
    await Supabase.initialize(
      url: Uri.base.origin,
      anonKey: 'demo',
      httpClient: DemoHttpClient(),
      // Server palsu hilang saat halaman dimuat ulang, jadi login lama tidak
      // boleh diingat: selalu mulai dari halaman pilih Admin / Salesman.
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
      ),
    );
    return;
  }
  await Supabase.initialize(
    url: Env.supabaseUrl,
    anonKey: Env.supabaseAnonKey,
  );
}

SupabaseClient get supabase => Supabase.instance.client;
