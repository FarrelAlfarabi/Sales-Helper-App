import 'package:flutter/material.dart';
import '../../core/theme_controller.dart';

import '../../core/help.dart';
import '../../core/env.dart';
import '../../core/supabase_client.dart';
import '../account/change_password_dialog.dart';
import '../account/demo_view_switch.dart';
import '../admin/store_assignment_screen.dart';
import '../admin/store_management_screen.dart';
import '../admin/user_management_screen.dart';
import '../attendance/clock_in_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../execution/campaign_management_screen.dart';
import '../execution/execution_form_screen.dart';
import '../execution/execution_gallery_screen.dart';
import '../insights/insights_screen.dart';
import '../leave/leave_review_screen.dart';
import '../reports/attendance_report_screen.dart';
import '../reports/sales_price_screen.dart';
import '../reports/daily_visit_summary_screen.dart';
import '../reports/shelf_check_report_screen.dart';
import '../reports/store_visit_report_screen.dart';
import '../shell/desktop_shell.dart';
import '../today/today_screen.dart';

// Gates the "Tambah Karyawan" tile specifically to this one account, per an
// explicit request that it be reachable only from this login -- not any
// account that happens to have role='admin'. This is a UI convenience
// only: the admin-create-user Edge Function independently re-checks this
// exact email (plus role='admin') server-side, so hiding/showing this
// tile is never itself the real access control.
const _kAdminEmail = 'farrel.abi.saleh@gmail.com';

/// Home menu. Redesigned from a grid-of-icons into grouped rows (a more
/// typical "settings/menu list" pattern) -- reads better once there are
/// 10+ destinations, and a flat list of ListTiles is also a lighter
/// widget tree than a grid of icon+label cells, which matters for the
/// "low device load" goal on top of just looking better.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SafeSetState<HomeScreen> {
  bool _isManagerOrAdmin = false;
  bool _loadingRole = true;
  String? _fullName;
  String _role = 'field_rep';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    try {
      final userId = supabase.auth.currentUser!.id;
      final row = await supabase
          .from('profiles')
          .select('role, full_name')
          .eq('id', userId)
          .single();
      setState(() {
        _isManagerOrAdmin = row['role'] == 'manager' || row['role'] == 'admin';
        _fullName = row['full_name'] as String?;
        _role = (row['role'] as String?) ?? 'field_rep';
      });
    } catch (_) {
      // Role check failing just hides manager tiles -- RLS is still the
      // real access control on every underlying table/screen regardless.
    } finally {
      setState(() => _loadingRole = false);
    }
  }

  /// Halaman dasbor web tidak punya AppBar sendiri (di layar lebar judulnya
  /// ada di dalam lembar). Di ponsel perlu AppBar supaya ada tombol kembali.
  void _pushBare(BuildContext context, Widget screen) {
    _push(context, Scaffold(appBar: AppBar(), body: screen));
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final email = supabase.auth.currentUser?.email ?? '';
    final isAdminAccount = email.toLowerCase() == _kAdminEmail ||
        (Env.demoMode && _role == 'admin');
    // Label peran mengikuti peran sebenarnya, bukan email: admin lain
    // (bukan akun pemilik) dulu tampil sebagai "Manajer".
    final roleLabel = kRoleLabels[_role] ?? 'Sales';
    final displayName = (_fullName != null &&
            _fullName!.trim().isNotEmpty &&
            !_fullName!.contains('@'))
        ? _fullName!.trim()
        : email.split('@').first;

    // Layar lebar (laptop): sidebar + lembar kerja. Ponsel tetap memakai menu di bawah.
    if (!_loadingRole && MediaQuery.of(context).size.width >= 900) {
      return DesktopShell(
        isManager: _isManagerOrAdmin,
        isAdminAccount: isAdminAccount,
        name: displayName,
        roleLabel: roleLabel,
      );
    }

    // Ponsel, sales: satu layar "Hari ini" dengan langkah berikutnya.
    if (!_loadingRole && !_isManagerOrAdmin) {
      return TodayScreen(name: displayName);
    }

    // Ponsel, manajer/admin: buka langsung di Dasbor. Semua menu ada di
    // tombol "Menu" kiri atas, dikelompokkan sama seperti sidebar laptop.
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 104,
        leading: Builder(
          builder: (ctx) => TextButton.icon(
            onPressed: () => Scaffold.of(ctx).openDrawer(),
            icon: const Icon(Icons.menu),
            label: const Text('Menu'),
          ),
        ),
        title: const Text('Dasbor'),
        actions: [
          const ThemeButton(),
          const HelpButton(HelpTopic.guide),
          PopupMenuButton<String>(
            tooltip: 'Akun',
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (v) => v == 'password'
                ? showChangePasswordDialog(context)
                : v == 'switch'
                    ? demoSwitchView(context)
                    : confirmSignOut(context),
            itemBuilder: (_) => [
              if (demoViewSwitchAvailable)
                PopupMenuItem(value: 'switch', child: Text(demoViewSwitchLabel)),
              const PopupMenuItem(value: 'password', child: Text('Ganti kata sandi')),
              const PopupMenuItem(value: 'logout', child: Text('Keluar')),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(children: [
                  Expanded(
                    child: Text(displayName,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(roleLabel,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
              _SectionHeader('Ringkasan'),
              _MenuRow(icon: Icons.space_dashboard_outlined, label: 'Dasbor',
                  subtitle: 'angka hari ini dan hal yang perlu perhatian',
                  onTap: () => Navigator.of(context).pop()),
              _MenuRow(icon: Icons.event_available_outlined, label: 'Laporan absensi',
                  subtitle: 'jam masuk dan pulang semua karyawan, dengan selfie',
                  onTap: () => _push(context, const AttendanceReportScreen())),
              _MenuRow(icon: Icons.fact_check_outlined, label: 'Ringkasan kunjungan harian',
                  subtitle: 'toko yang dikunjungi dan permintaan restok per sales',
                  onTap: () => _push(context, const DailyVisitSummaryScreen())),
              _MenuRow(icon: Icons.pin_drop_outlined, label: 'Laporan kunjungan',
                  subtitle: 'semua kunjungan toko, di dalam atau di luar zona',
                  onTap: () => _push(context, const StoreVisitReportScreen())),
              _SectionHeader('Orang dan toko'),
              _MenuRow(icon: Icons.fact_check_outlined, label: 'Persetujuan izin dan cuti',
                  subtitle: 'setujui atau tolak pengajuan karyawan',
                  onTap: () => _push(context, const LeaveReviewScreen())),
              if (isAdminAccount)
                _MenuRow(icon: Icons.group_outlined, label: 'Karyawan',
                    subtitle: 'daftar karyawan, tambah akun, atur ulang kata sandi',
                    onTap: () => _push(context, const UserManagementScreen())),
              _MenuRow(icon: Icons.assignment_ind_outlined, label: 'Penugasan toko',
                  subtitle: 'sales mana memegang toko mana',
                  onTap: () => _push(context, const StoreAssignmentScreen())),
              _MenuRow(icon: Icons.store_mall_directory_outlined, label: 'Toko',
                  subtitle: 'tambah atau ubah toko, titik lokasi, dan radius zona',
                  onTap: () => _push(context, const StoreManagementScreen())),
              _MenuRow(icon: Icons.campaign_outlined, label: 'Kampanye',
                  subtitle: 'kampanye dan foto yang diminta',
                  onTap: () => _push(context, const CampaignManagementScreen())),
              _SectionHeader('Data lapangan'),
              _MenuRow(icon: Icons.photo_library_outlined, label: 'Galeri foto',
                  subtitle: 'foto kampanye dari lapangan, dengan peringkat',
                  onTap: () => _push(context, const ExecutionGalleryScreen())),
              _MenuRow(icon: Icons.photo_camera_outlined, label: 'Laporan cek rak',
                  subtitle: 'foto rak dan saran AI dari semua sales',
                  onTap: () => _push(context, const ShelfCheckReportScreen())),
              _MenuRow(icon: Icons.bar_chart_outlined, label: 'Penjualan dan harga',
                  subtitle: 'unit terjual dan harga rak 30 hari terakhir',
                  onTap: () => _pushBare(context, const SalesPriceScreen())),
              _MenuRow(icon: Icons.auto_awesome_outlined, label: 'Wawasan AI',
                  subtitle: 'ringkasan dan saran dari data penjualan, harga, dan rak',
                  onTap: () => _push(context, const InsightsScreen())),
              _SectionHeader('Pekerjaanmu sendiri'),
              _MenuRow(icon: Icons.fingerprint, label: 'Absensi',
                  subtitle: 'absen masuk dan pulang dengan selfie dan lokasi',
                  onTap: () => _push(context, const ClockInScreen())),
              _MenuRow(icon: Icons.campaign_outlined, label: 'Foto kampanye',
                  subtitle: 'foto poster dan materi promosi di toko',
                  onTap: () => _push(context, const ExecutionFormScreen())),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      body: _loadingRole
          ? const Center(child: CircularProgressIndicator())
          : const DashboardScreen(),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 22, color: cs.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                      if (subtitle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(subtitle!,
                              style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
