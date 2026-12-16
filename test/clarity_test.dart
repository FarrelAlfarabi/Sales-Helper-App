import 'package:flutter_test/flutter_test.dart';
import 'package:zonein/core/demo/demo_data.dart';
import 'package:zonein/features/admin/user_management_screen.dart';
import 'package:zonein/features/shelf_check/shelf_check_screen.dart';

/// Tes untuk perbaikan "mudah dipahami": teks Indonesia dan data demo yang
/// menunjukkan masalah nyata di Dasbor.
void main() {
  test('hasil Cek Rak memakai bahasa Indonesia', () {
    expect(stockStatusLabel('out'), 'HABIS');
    expect(stockStatusLabel('low'), 'SEDIKIT');
    expect(stockStatusLabel('ok'), 'CUKUP');
    expect(shelfRowLabel('eye'), 'sejajar mata');
    expect(confidenceLabel('medium'), 'sedang');
  });

  test('error fungsi admin diterjemahkan', () {
    expect(adminErrorText('A user with this email address has already been registered', 422),
        'Email ini sudah dipakai akun lain.');
    expect(adminErrorText('Not authorized', 403), 'Akunmu tidak punya izin untuk ini.');
    expect(adminErrorText('Peran tidak dikenal.', 400), 'Peran tidak dikenal.');
    expect(adminErrorText('Unknown action', 400), 'Permintaan gagal. Coba lagi atau hubungi admin.');
  });

  test('data demo hari ini menunjukkan masalah untuk Dasbor', () {
    final d = DemoData();
    final now = DateTime.now();
    bool today(dynamic iso) {
      final x = DateTime.parse('$iso').toLocal();
      return x.year == now.year && x.month == now.month && x.day == now.day;
    }

    final reps = d.tables['profiles']!.where((p) => p['role'] == 'field_rep' && p['is_active'] == true).toList();
    final inIds = d.tables['attendance_records']!.where((a) => today(a['clock_in_at'])).map((a) => a['employee_id']).toSet();
    expect(reps.where((r) => !inIds.contains(r['id'])), isNotEmpty, reason: 'ada sales belum absen');
    expect(d.tables['store_visits']!.where((v) => today(v['visit_started_at']) && v['is_within_geofence'] == false),
        isNotEmpty, reason: 'ada kunjungan di luar zona hari ini');
    final gaps = d.tables['shelf_checks']!
        .where((s) => today(s['created_at']))
        .expand((s) => (s['analysis']['gaps'] as List));
    expect(gaps, isNotEmpty, reason: 'ada rak kosong hari ini');
  });
}
