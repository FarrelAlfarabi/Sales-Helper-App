import 'package:flutter/material.dart';

import '../../core/env.dart';
import '../../core/supabase_client.dart';
import '../../core/theme_controller.dart';
import '../account/demo_view_switch.dart';
import 'login_screen.dart';

/// Halaman pembuka: pilih masuk sebagai Admin atau Salesman / Karyawan.
///
/// Build asli (Supabase): pilihan ini HANYA membuka layar login biasa.
/// Pilihan tidak pernah memberi peran apa pun; peran selalu datang dari
/// akun (profil di database). Admin yang memilih "Salesman" tetap admin,
/// dan karyawan yang memilih "Admin" tetap karyawan.
///
/// Mode demo (server palsu di memori): pilihan langsung masuk dengan akun
/// demo yang sesuai, sama seperti tombol ganti tampilan demo.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

enum _Pilihan { admin, salesman }

class _LandingScreenState extends State<LandingScreen>
    with SafeSetState<LandingScreen> {
  _Pilihan? _pilihan;
  bool _memuat = false;
  String? _error;

  Future<void> _pilih(_Pilihan p) async {
    if (!Env.demoMode) {
      setState(() => _pilihan = p);
      return;
    }
    setState(() {
      _memuat = true;
      _error = null;
    });
    try {
      await demoSignInAs(admin: p == _Pilihan.admin);
      // Sukses: AuthGate pindah ke HomeScreen sendiri.
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pilihan = _pilihan;
    if (pilihan != null) {
      return LoginScreen(
        roleLabel: pilihan == _Pilihan.admin ? 'Admin' : 'Sales',
        onBack: () => setState(() => _pilihan = null),
      );
    }

    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: const [ThemeButton()],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Zonein',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Selamat datang! Masuk sebagai siapa?',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  _KartuPeran(
                    icon: Icons.admin_panel_settings_outlined,
                    judul: 'Admin',
                    keterangan: 'Untuk manajer dan admin. Lihat dasbor tim, '
                        'setujui izin, kelola karyawan dan toko.',
                    onTap: _memuat ? null : () => _pilih(_Pilihan.admin),
                  ),
                  const SizedBox(height: 16),
                  _KartuPeran(
                    icon: Icons.storefront_outlined,
                    judul: 'Sales',
                    keterangan: 'Untuk sales di lapangan. Absen masuk, '
                        'kunjungi toko, catat penjualan dan harga.',
                    onTap: _memuat ? null : () => _pilih(_Pilihan.salesman),
                  ),
                  if (_memuat) ...[
                    const SizedBox(height: 24),
                    const Center(child: CircularProgressIndicator()),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Gagal masuk: $_error',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                  if (Env.demoMode) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Mode demo: data contoh, tidak tersambung ke server. '
                      'Tampilan bisa diganti lagi dari menu Akun.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KartuPeran extends StatelessWidget {
  const _KartuPeran({
    required this.icon,
    required this.judul,
    required this.keterangan,
    required this.onTap,
  });

  final IconData icon;
  final String judul;
  final String keterangan;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: cs.primaryContainer,
                foregroundColor: cs.onPrimaryContainer,
                child: Icon(icon, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(keterangan,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
