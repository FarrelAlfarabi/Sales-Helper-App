import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'core/supabase_client.dart' as core;
import 'core/theme.dart';
import 'core/theme_controller.dart';
import 'features/auth/landing_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // IBM Plex Sans is bundled in assets/google_fonts, so never fetch it at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  Intl.defaultLocale = 'id';
  await initializeDateFormatting('id');
  await ThemeController.load();
  // Supabase init used to be awaited here, before runApp() -- meaning
  // nothing painted at all (a blank white tab, no spinner, no error) until
  // it finished. If that call is slow or silently stuck (blocked network,
  // wrong URL/key), the user just sees a permanently white screen with no
  // signal anything is wrong. Found from a real "white screen" report with
  // no console errors -- moved init to run *after* the first frame, behind
  // a visible loading/error state (see BootGate below).
  runApp(const ZoneinApp());
}

class ZoneinApp extends StatelessWidget {
  const ZoneinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Zonein',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        home: const BootGate(),
      ),
    );
  }
}

/// Runs Supabase init with a visible loading state and a hard timeout, so a
/// slow/blocked network call shows an error instead of an indefinite blank
/// screen. 15s is a guess for a debug web build on a Codespace, not a
/// measured value -- revisit if it's too tight for slower connections.
class BootGate extends StatefulWidget {
  const BootGate({super.key});

  @override
  State<BootGate> createState() => _BootGateState();
}

class _BootGateState extends State<BootGate> with core.SafeSetState<BootGate> {
  late final Future<void> _init = core.initSupabase().timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception(
          'Server tidak merespons setelah 15 detik. Periksa koneksi internet '
          'lalu muat ulang halaman.',
        ),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _init,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal memulai Zonein.\n${core.friendlyError(snapshot.error!)}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        return const AuthGate();
      },
    );
  }
}

/// Routes to Login or Home based on the real Supabase Auth session -- there
/// is no "logged in" state outside of an actual auth.users session.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> with core.SafeSetState<AuthGate> {
  late final Stream<AuthState> _authStateStream =
      core.supabase.auth.onAuthStateChange;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _authStateStream,
      initialData: AuthState(
        AuthChangeEvent.initialSession,
        core.supabase.auth.currentSession,
      ),
      builder: (context, snapshot) {
        final session =
            snapshot.data?.session ?? core.supabase.auth.currentSession;
        if (session != null) {
          // Kunci per pengguna: ganti akun (mis. tombol ganti tampilan demo) memuat ulang peran.
          return HomeScreen(key: ValueKey(session.user.id));
        }
        // Build asli dengan AUTO_LOGIN (sementara) tetap masuk otomatis.
        if (Env.autoLogin && !Env.demoMode) return const _AutoLogin();
        // Demo: halaman pembuka pilih Admin / Sales (langsung masuk akun demo).
        // Build asli: langsung ke satu layar login, karena peran datang dari
        // akun, bukan dari pilihan di halaman pembuka.
        return Env.demoMode ? const LandingScreen() : const LoginScreen();
      },
    );
  }
}

/// TEMPORARY (see Env.autoLogin): signs in with the build-time account and
/// lets AuthGate swap to HomeScreen. If it fails, show the normal login
/// screen with the reason instead of a dead end.
class _AutoLogin extends StatefulWidget {
  const _AutoLogin();

  @override
  State<_AutoLogin> createState() => _AutoLoginState();
}

class _AutoLoginState extends State<_AutoLogin> with core.SafeSetState<_AutoLogin> {
  String? _error;

  @override
  void initState() {
    super.initState();
    core.supabase.auth
        .signInWithPassword(
            email: Env.autoLoginEmail.isEmpty && Env.demoMode
                ? 'demo.admin@zonein.app'
                : Env.autoLoginEmail,
            password: Env.autoLoginPassword)
        .then<void>((_) {}, onError: (Object e) {
      setState(() => _error = core.friendlyError(e));
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Gagal masuk otomatis.\n$_error',
                    textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginScreen())),
                  child: const Text('Masuk manual'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
