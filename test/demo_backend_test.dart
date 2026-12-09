import 'package:flutter_test/flutter_test.dart';
import 'package:supabase/supabase.dart';
import 'package:zonein/core/demo/demo_http_client.dart';

/// Mode demo memakai server palsu di memori. Tes ini menjalankan pola query
/// yang dipakai layar aplikasi terhadap server palsu itu.
void main() {
  late SupabaseClient c;
  late String uid;

  setUp(() async {
    c = SupabaseClient('http://localhost', 'demo', httpClient: DemoHttpClient());
    final s = await c.auth
        .signInWithPassword(email: 'tester@zonein.app', password: 'apa saja');
    uid = s.user!.id;
  });

  test('profil, toko penugasan, dan embed', () async {
    final p = await c.from('profiles').select('role, full_name').eq('id', uid).single();
    expect(p['role'], 'field_rep');
    final a = await c
        .from('store_assignments')
        .select('stores(id, name, code)')
        .eq('employee_id', uid)
        .eq('is_active', true);
    expect(a.length, 4); // rencana kunjungan Dewi: 4 toko
    expect(a.first['stores']['name'], isNotNull);
  });

  test('kunjungan: jarak dan geofence dihitung', () async {
    final a = await c.from('store_assignments').select('stores(id, latitude, longitude)').eq('employee_id', uid);
    final s = a.first['stores'];
    final row = await c.from('store_visits').insert({
      'employee_id': uid,
      'store_id': s['id'],
      'check_in_latitude': s['latitude'],
      'check_in_longitude': s['longitude'],
    }).select().single();
    expect(row['is_within_geofence'], true);
  });

  test('absen masuk lalu pulang', () async {
    await c.from('attendance_records').insert({
      'employee_id': uid,
      'clock_in_latitude': -6.2,
      'clock_in_longitude': 106.8,
      'clock_in_selfie_url': 'x.jpg',
    });
    final open = await c
        .from('attendance_records')
        .select()
        .eq('employee_id', uid)
        .filter('clock_out_at', 'is', null)
        .order('clock_in_at', ascending: false)
        .limit(1);
    expect(open.length, 1);
    await c.from('attendance_records').update({'clock_out_at': DateTime.now().toUtc().toIso8601String()}).eq('id', open.first['id']);
    final again = await c.from('attendance_records').select().eq('employee_id', uid).filter('clock_out_at', 'is', null);
    expect(again.where((r) => r['id'] == open.first['id']), isEmpty);
  });

  test('cuti: tambah, hapus; upsert aksi rak; laporan eksekusi', () async {
    await c.from('leave_requests').insert({
      'employee_id': uid, 'leave_type': 'sick', 'start_date': '2026-12-02', 'end_date': '2026-12-03',
    });
    final l = await c.from('leave_requests').select().eq('employee_id', uid).eq('status', 'pending');
    expect(l, isNotEmpty);
    await c.from('leave_requests').delete().eq('id', l.first['id']);

    final sc = await c.from('shelf_checks').select('id').limit(1).single();
    await c.from('shelf_check_actions').upsert(
        {'shelf_check_id': sc['id'], 'employee_id': uid, 'actions': ['no_action']},
        onConflict: 'shelf_check_id');
    final acts = await c.from('shelf_check_actions').select('actions, note').eq('shelf_check_id', sc['id']);
    expect(acts.length, 1);

    final camp = await c.from('campaigns').select('id, name, photo_slots').eq('is_active', true).order('name');
    final store = await c.from('stores').select('id').limit(1).single();
    final rep = await c.from('execution_reports').insert({
      'employee_id': uid, 'store_id': store['id'], 'campaign_id': camp.first['id'], 'report_month': '2026-12-01',
    }).select('id').single();
    await c.from('execution_photos').insert([
      {'report_id': rep['id'], 'slot_label': 'a', 'photo_path': 'p.jpg'},
    ]);
  });

  test('fungsi Edge palsu dan kunci unik toko', () async {
    final store = await c.from('stores').select('id').limit(1).single();
    final r = await c.functions.invoke('shelf-check', body: {'store_id': store['id'], 'photo_path': 'p.jpg'});
    expect((r.data as Map)['shelf_check']['summary'], isNotNull);
    final i = await c.functions.invoke('sales-insights', body: {'days': 30});
    expect((i.data as Map)['insight']['insight']['headline'], isNotNull);
    expect(
      () => c.from('stores').insert({'code': 'demo-jkt-01', 'name': 'x', 'latitude': 0, 'longitude': 0}),
      throwsA(isA<PostgrestException>()),
    );
  });
}
