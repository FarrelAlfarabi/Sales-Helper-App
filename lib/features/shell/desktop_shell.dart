import 'package:flutter/material.dart';
import '../today/today_screen.dart';
import '../../core/theme_controller.dart';

import '../../core/help.dart';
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
import '../leave/leave_screen.dart';
import '../pricing/pricing_screen.dart';
import '../reports/attendance_report_screen.dart';
import '../reports/sales_price_screen.dart';
import '../reports/daily_visit_summary_screen.dart';
import '../reports/shelf_check_report_screen.dart';
import '../reports/store_visit_report_screen.dart';
import '../sales/sales_entry_screen.dart';
import '../shelf_check/shelf_check_screen.dart';
import '../store_visit/store_visit_screen.dart';
import '../summary/summary_screen.dart';

class _Item {
  const _Item(this.label, this.icon, this.build);
  final String label;
  final IconData icon;
  final Widget Function() build;
}

class _Group {
  const _Group(this.title, this.items);
  final String title;
  final List<_Item> items;
}

/// Tata letak layar lebar (Option A "Lembar Kerja"): sidebar di atas kanvas
/// hijau muda dan lembar putih berisi halaman. Dipakai di layar >= 900 px.
/// Layar sempit tetap memakai menu ponsel.
class DesktopShell extends StatefulWidget {
  const DesktopShell({
    super.key,
    required this.isManager,
    required this.isAdminAccount,
    required this.name,
    required this.roleLabel,
  });

  final bool isManager;
  final bool isAdminAccount;
  final String name;
  final String roleLabel;

  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> with SafeSetState<DesktopShell> {
  late final List<_Group> _groups = _buildGroups();
  late _Item _current = _groups.first.items.first;

  List<_Group> _buildGroups() {
    if (!widget.isManager) {
      return [
        _Group('Pekerjaanmu', [
          _Item('Hari ini', Icons.today_outlined, () => TodayScreen(name: widget.name, embedded: true)),
          _Item('Absensi', Icons.fingerprint, () => const ClockInScreen()),
          _Item('Kunjungan toko', Icons.storefront_outlined, () => const StoreVisitScreen()),
          _Item('Cek rak', Icons.photo_camera_outlined, () => const ShelfCheckScreen()),
          _Item('Foto kampanye', Icons.campaign_outlined, () => const ExecutionFormScreen()),
          _Item('Catat penjualan', Icons.point_of_sale, () => const SalesEntryScreen()),
          _Item('Catat harga', Icons.sell_outlined, () => const PricingScreen()),
          _Item('Izin dan cuti', Icons.beach_access_outlined, () => const LeaveScreen()),
        ]),
        _Group('Ringkasan', [
          _Item('Riwayat absensi', Icons.badge_outlined, () => const AttendanceReportScreen(mine: true)),
          _Item('Ringkasan bulan ini', Icons.insights_outlined, () => const SummaryScreen()),
        ]),
      ];
    }
    return [
      _Group('Ringkasan', [
        _Item('Dasbor', Icons.space_dashboard_outlined, () => const DashboardScreen()),
        _Item('Laporan absensi', Icons.event_available_outlined, () => const AttendanceReportScreen()),
        _Item('Kunjungan harian', Icons.fact_check_outlined, () => const DailyVisitSummaryScreen()),
        _Item('Laporan kunjungan', Icons.pin_drop_outlined, () => const StoreVisitReportScreen()),
      ]),
      _Group('Orang dan toko', [
        _Item('Izin dan cuti', Icons.beach_access_outlined, () => const LeaveReviewScreen()),
        if (widget.isAdminAccount) _Item('Karyawan', Icons.group_outlined, () => const UserManagementScreen()),
        _Item('Penugasan toko', Icons.assignment_ind_outlined, () => const StoreAssignmentScreen()),
        _Item('Toko', Icons.store_mall_directory_outlined, () => const StoreManagementScreen()),
        _Item('Kampanye', Icons.campaign_outlined, () => const CampaignManagementScreen()),
      ]),
      _Group('Data lapangan', [
        _Item('Galeri foto', Icons.photo_library_outlined, () => const ExecutionGalleryScreen()),
        _Item('Laporan cek rak', Icons.photo_camera_outlined, () => const ShelfCheckReportScreen()),
        _Item('Penjualan dan harga', Icons.bar_chart_outlined, () => const SalesPriceScreen()),
        _Item('Wawasan AI', Icons.auto_awesome_outlined, () => const InsightsScreen()),
      ]),
      // Admin dan manajer hanya memantau: tidak ada absensi atau tugas lapangan.
    ];
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final canvas = dark ? const Color(0xFF0A100E) : cs.surfaceContainerHighest;

    return Scaffold(
      backgroundColor: canvas,
      body: Row(children: [
        SizedBox(
          width: 224,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 8, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                child: Text('Zonein',
                    style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: cs.primary)),
              ),
              Expanded(
                child: ListView(children: [
                  for (final g in _groups) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
                      child: Row(children: [
                        Text(g.title.toUpperCase(),
                            style: t.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9)),
                        const SizedBox(width: 8),
                        Expanded(child: Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6))),
                      ]),
                    ),
                    for (final it in g.items) _NavTile(
                      label: it.label,
                      icon: it.icon,
                      selected: identical(it, _current),
                      onTap: () => setState(() => _current = it),
                    ),
                  ],
                ]),
              ),
              const Divider(height: 12),
              // Satu tombol akun (nama, peran, tema, panduan, keluar) supaya
              // semua menu kerja muat di layar laptop 768 px tanpa digulir.
              PopupMenuButton<String>(
                tooltip: 'Akun dan bantuan',
                onSelected: (v) => switch (v) {
                  'switch' => demoSwitchView(context),
                  'help' => showHelpSheet(context, HelpTopic.guide),
                  'password' => showChangePasswordDialog(context),
                  'light' => ThemeController.set(ThemeMode.light),
                  'dark' => ThemeController.set(ThemeMode.dark),
                  'system' => ThemeController.set(ThemeMode.system),
                  _ => confirmSignOut(context),
                },
                itemBuilder: (_) {
                  final m = ThemeController.mode.value;
                  PopupMenuItem<String> theme(String v, ThemeMode tm, String label, IconData ic) => PopupMenuItem(
                        value: v,
                        child: Row(children: [
                          Icon(ic, size: 18),
                          const SizedBox(width: 10),
                          Expanded(child: Text(label)),
                          if (m == tm) const Icon(Icons.check, size: 18),
                        ]),
                      );
                  return [
                    if (demoViewSwitchAvailable)
                      PopupMenuItem(value: 'switch', child: Text(demoViewSwitchLabel)),
                    const PopupMenuItem(value: 'help', child: Text('Panduan')),
                    const PopupMenuItem(value: 'password', child: Text('Ganti kata sandi')),
                    const PopupMenuDivider(),
                    theme('light', ThemeMode.light, 'Tampilan terang', Icons.light_mode_outlined),
                    theme('dark', ThemeMode.dark, 'Tampilan gelap', Icons.dark_mode_outlined),
                    theme('system', ThemeMode.system, 'Ikuti perangkat', Icons.brightness_auto_outlined),
                    const PopupMenuDivider(),
                    const PopupMenuItem(value: 'logout', child: Text('Keluar')),
                  ];
                },
                child: Semantics(
                  button: true,
                  label: 'Akun dan bantuan',
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                    child: Row(children: [
                      Icon(Icons.account_circle_outlined, size: 22, color: cs.onSurfaceVariant),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(widget.name,
                              style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          Text('${widget.roleLabel} · Menu akun',
                              style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ]),
                      ),
                      Icon(Icons.unfold_more, size: 18, color: cs.onSurfaceVariant),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ColoredBox(
                color: cs.surface,
                // Navigator sendiri per halaman: layar yang dibuka dari dalam
                // (mis. impor CSV) tetap tampil di dalam lembar putih.
                child: Navigator(
                  key: ValueKey(_current.label),
                  onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _current.build()),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}


class _NavTile extends StatelessWidget {
  const _NavTile({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = cs.primary.withValues(alpha: dark ? 0.22 : 0.14);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Material(
        color: selected ? fill : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          mouseCursor: SystemMouseCursors.click,
          hoverColor: cs.primary.withValues(alpha: dark ? 0.12 : 0.08),
          child: Stack(children: [
            Container(
              constraints: const BoxConstraints(minHeight: 38),
              padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
              alignment: Alignment.centerLeft,
              child: Row(children: [
                Icon(icon, size: 20, color: selected ? cs.primary : cs.onSurface.withValues(alpha: 0.85)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurface,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                  ),
                ),
              ]),
            ),
            if (selected)
              Positioned(
                left: 0,
                top: 8,
                bottom: 8,
                child: Container(
                  width: 3,
                  decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(2)),
                ),
              ),
          ]),
        ),
      ),
    ),
    );
  }
}
