import 'dart:math';

/// Data contoh (Bahasa Indonesia) untuk mode demo tanpa database.
/// Semua tanggal dihitung dari hari ini, jadi layar selalu terlihat "hidup".
/// Tidak ada yang dikirim ke server mana pun.
class DemoData {
  DemoData() {
    _seed();
  }

  final Map<String, List<Map<String, dynamic>>> tables = {};
  final List<Map<String, dynamic>> users = []; // id, email, full_name, role
  final _rnd = Random(42);

  static String isoUtc(DateTime d) => d.toUtc().toIso8601String();
  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // Deterministic ids: the browser keeps the demo session across reloads, so
  // the user id must be the same on every page load or the profile is lost.
  int _idSeq = 0;
  String uuid() {
    final n = (++_idSeq).toRadixString(16).padLeft(12, '0');
    return '00000000-0000-4000-8000-$n';
  }

  List<Map<String, dynamic>> t(String name) =>
      tables.putIfAbsent(name, () => []);

  Map<String, dynamic> addUser(String email, String name, String role,
      {String? phone}) {
    final id = uuid();
    final u = {'id': id, 'email': email, 'full_name': name, 'role': role};
    users.add(u);
    t('profiles').add({
      'id': id,
      'employee_code': 'DEMO-${(users.length).toString().padLeft(3, '0')}',
      'full_name': name,
      'role': role,
      'phone': phone,
      'avatar_url': null,
      'is_active': true,
      'created_at': isoUtc(DateTime.now()),
      'updated_at': isoUtc(DateTime.now()),
    });
    return u;
  }

  void _seed() {
    final now = DateTime.now().toUtc();
    // Hari ini menurut WIB (UTC+7), dipakai untuk jam kerja yang masuk akal.
    final wib = now.add(const Duration(hours: 7));
    DateTime at(int daysAgo, int hour, int minute) => DateTime.utc(
            wib.year, wib.month, wib.day - daysAgo, hour, minute)
        .subtract(const Duration(hours: 7));

    final admin =
        addUser('demo.admin@zonein.app', 'Admin Demo', 'admin', phone: '081200000099');
    final mgr =
        addUser('demo.manager@zonein.app', 'Maya Kusuma', 'manager', phone: '081200000000');
    final reps = [
      addUser('tester@zonein.app', 'Dewi Lestari', 'field_rep', phone: '081200000001'),
      addUser('demo.rep2@zonein.app', 'Rudi Hartono', 'field_rep', phone: '081200000002'),
      addUser('demo.rep3@zonein.app', 'Sari Wulandari', 'field_rep', phone: '081200000003'),
      addUser('demo.rep4@zonein.app', 'Agus Setiawan', 'field_rep', phone: '081200000004'),
      addUser('demo.rep5@zonein.app', 'Putri Rahayu', 'field_rep', phone: '081200000005'),
      addUser('demo.rep6@zonein.app', 'Budi Santoso', 'field_rep', phone: '081200000006'),
    ];

    // Toko
    const storeRows = [
      ['DEMO-JKT-01', 'Indomaret Kemang Raya', 'Jl. Kemang Raya, Jakarta Selatan', -6.2615, 106.8133, 100],
      ['DEMO-JKT-02', 'Alfamart Cipete', 'Jl. Cipete Raya, Jakarta Selatan', -6.2780, 106.8000, 100],
      ['DEMO-JKT-03', 'Superindo Fatmawati', 'Jl. RS Fatmawati, Jakarta Selatan', -6.2920, 106.7970, 150],
      ['DEMO-JKT-04', 'Indomaret Tebet Barat', 'Jl. Tebet Barat Dalam, Jakarta Selatan', -6.2386, 106.8530, 100],
      ['DEMO-JKT-05', 'Alfamidi Kuningan', 'Jl. HR Rasuna Said, Jakarta Selatan', -6.2297, 106.8310, 100],
      ['DEMO-JKT-06', 'Ranch Market Senopati', 'Jl. Senopati, Jakarta Selatan', -6.2350, 106.8110, 150],
      ['DEMO-JKT-07', 'Alfamart Kelapa Gading', 'Jl. Boulevard Raya, Jakarta Utara', -6.1580, 106.9050, 100],
      ['DEMO-JKT-08', 'Indomaret Pluit', 'Jl. Pluit Selatan, Jakarta Utara', -6.1270, 106.7900, 100],
      ['DEMO-JKT-09', 'Superindo Cengkareng', 'Jl. Daan Mogot, Jakarta Barat', -6.1500, 106.7350, 150],
      ['DEMO-BDG-01', 'Indomaret Dago', 'Jl. Ir. H. Juanda, Bandung', -6.8860, 107.6130, 100],
      ['DEMO-BDG-02', 'Alfamart Buah Batu', 'Jl. Buah Batu, Bandung', -6.9510, 107.6350, 100],
      ['DEMO-BDG-03', 'Superindo Setiabudi', 'Jl. Setiabudi, Bandung', -6.8620, 107.5950, 150],
    ];
    final stores = <Map<String, dynamic>>[];
    for (final s in storeRows) {
      final row = {
        'id': uuid(),
        'code': s[0],
        'name': s[1],
        'address': s[2],
        'latitude': s[3],
        'longitude': s[4],
        'geofence_radius_meters': s[5],
        'is_active': true,
        'created_by': mgr['id'],
        'created_at': isoUtc(at(30, 9, 0)),
        'updated_at': isoUtc(at(30, 9, 0)),
      };
      stores.add(row);
      t('stores').add(row);
    }

    // Penugasan: tiap sales tiga toko; akun admin ikut memegang tiga toko Jakarta
    // supaya alur "Hari ini" bisa dicoba.
    final assignTo = <Map<String, dynamic>, List<int>>{
      reps[0]: [0, 1, 2],
      reps[1]: [3, 4, 5],
      reps[2]: [6, 7, 8],
      reps[3]: [9, 10],
      reps[4]: [11],
      reps[5]: [9, 11],
      admin: [0, 1, 2],
    };
    assignTo.forEach((u, idxs) {
      for (final i in idxs) {
        t('store_assignments').add({
          'id': uuid(),
          'employee_id': u['id'],
          'store_id': stores[i]['id'],
          'is_active': true,
          'assigned_at': isoUtc(at(20, 9, 0)),
          'assigned_by': mgr['id'],
        });
      }
    });

    // Produk
    const productNames = [
      ['Rexona Men Deodorant Roll On 45ml', 'Rexona'],
      ['Rexona Women Spray 150ml', 'Rexona'],
      ['Dove Deo Original 50ml', 'Dove'],
      ['Dove Shampoo Daily Shine 170ml', 'Dove'],
      ['Indomie Mi Goreng', 'Indomie'],
      ['Indomie Cabe Ijo', 'Indomie'],
      ['Sunlight Jeruk Nipis 755ml', 'Sunlight'],
      ['Pepsodent Pencegah Gigi Berlubang 190g', 'Pepsodent'],
      ['Lifebuoy Sabun Cair 450ml', 'Lifebuoy'],
      ['Sariwangi Teh Celup 25s', 'Sariwangi'],
      ['Bango Kecap Manis 275ml', 'Bango'],
      ['Royco Kaldu Ayam 100g', 'Royco'],
    ];
    for (final p in productNames) {
      t('products').add({
        'id': uuid(),
        'name': p[0],
        'brand': p[1],
        'is_active': true,
        'created_at': isoUtc(at(30, 9, 0)),
      });
    }

    // Kampanye
    const campaigns = [
      ['Rexona', ['Poster di depan toko', 'Poster dekat produk', 'QR di kasir']],
      ['Dove Deo', ['Display ujung rak', 'Wobbler di rak']],
      ['Indomie Cabe Ijo', ['Standing banner', 'Display di kasir', 'Rak promo']],
      ['Internal Campaign', ['Foto rak utama']],
    ];
    final camps = <Map<String, dynamic>>[];
    for (final c in campaigns) {
      final row = {
        'id': uuid(),
        'name': c[0],
        'photo_slots': c[1],
        'is_active': true,
        'created_at': isoUtc(at(30, 9, 0)),
      };
      camps.add(row);
      t('campaigns').add(row);
    }

    // Absensi, kunjungan, dan laporan 7 hari terakhir
    final fieldReps = reps;
    for (var day = 6; day >= 0; day--) {
      for (var ri = 0; ri < fieldReps.length; ri++) {
        final rep = fieldReps[ri];
        // Satu sales libur di hari tertentu supaya laporan tidak seragam.
        if ((day + ri) % 7 == 3) continue;
        final late = (day * 3 + ri) % 5 == 0;
        final inAt = at(day, late ? 8 : 7, late ? 20 + ri : 30 + ri * 3);
        final today = day == 0;
        final openToday = today && ri % 2 == 1;
        final storeIdxs = assignTo[rep]!;
        final rec = <String, dynamic>{
          'id': uuid(),
          'employee_id': rep['id'],
          'clock_in_at': isoUtc(inAt),
          'clock_in_latitude': -6.2615 + _rnd.nextDouble() * 0.01,
          'clock_in_longitude': 106.8133 + _rnd.nextDouble() * 0.01,
          'clock_in_accuracy_meters': 8 + _rnd.nextInt(20).toDouble(),
          'clock_in_selfie_url': '${rep['id']}/demo-selfie.jpg',
          'clock_out_at': openToday ? null : isoUtc(at(day, 16, 10 + ri * 4)),
          'clock_out_latitude': openToday ? null : -6.2615,
          'clock_out_longitude': openToday ? null : 106.8133,
          'clock_out_accuracy_meters': openToday ? null : 12.0,
          'clock_out_selfie_url': openToday ? null : '${rep['id']}/demo-selfie-out.jpg',
          'created_at': isoUtc(inAt),
          'updated_at': isoUtc(inAt),
        };
        t('attendance_records').add(rec);

        var hour = 9;
        for (final si in storeIdxs) {
          if (today && hour > 12) break;
          final s = stores[si];
          final inside = _rnd.nextInt(10) > 1;
          final dist = inside ? 8 + _rnd.nextInt(60) : 140 + _rnd.nextInt(200);
          final started = at(day, hour, 5 + _rnd.nextInt(40));
          final restock = _rnd.nextInt(5) == 0;
          final visit = {
            'id': uuid(),
            'employee_id': rep['id'],
            'store_id': s['id'],
            'visit_started_at': isoUtc(started),
            'visit_ended_at': isoUtc(started.add(Duration(minutes: 20 + _rnd.nextInt(25)))),
            'check_in_latitude': s['latitude'],
            'check_in_longitude': s['longitude'],
            'check_in_accuracy_meters': 10.0,
            'store_photo_url': '${rep['id']}/demo-toko.jpg',
            'notes': null,
            'distance_from_store_meters': dist.toDouble(),
            'is_within_geofence': inside,
            'restock_requested': restock,
            'restock_note': restock ? 'Stok Rexona roll on tinggal 2 pak, mohon dikirim ulang.' : null,
            'created_at': isoUtc(started),
            'updated_at': isoUtc(started),
          };
          t('store_visits').add(visit);
          t('product_placements').add({
            'id': uuid(),
            'store_visit_id': visit['id'],
            'placement_type': 'main_shelf',
            'photo_url': '${rep['id']}/demo-rak.jpg',
            'notes': null,
            'created_at': isoUtc(started),
          });
          hour += 2;
        }

        // Penjualan dan harga
        final sName = stores[storeIdxs.first]['id'];
        for (var k = 0; k < 3; k++) {
          final p = productNames[(ri * 2 + day + k) % productNames.length];
          t('sales_reports').add({
            'id': uuid(),
            'employee_id': rep['id'],
            'store_id': sName,
            'product_name': p[0],
            'units_sold': 6 + _rnd.nextInt(40),
            'sale_date': dateOnly(wib.subtract(Duration(days: day))),
            'created_at': isoUtc(at(day, 15, 20 + k)),
          });
        }
        if (day < 5) {
          final p = productNames[(ri + day) % productNames.length];
          t('price_reports').add({
            'id': uuid(),
            'employee_id': rep['id'],
            'store_id': sName,
            'product_name': p[0],
            'price_idr': (12 + _rnd.nextInt(30)) * 1000 - 100,
            'is_promo': _rnd.nextInt(4) == 0,
            'notes': null,
            'created_at': isoUtc(at(day, 14, 10)),
          });
        }
      }
    }

    // Cek Rak (hasil analisis foto)
    for (var i = 0; i < 4; i++) {
      final rep = reps[i % reps.length];
      final store = stores[assignTo[rep]!.first];
      final check = {
        'id': uuid(),
        'employee_id': rep['id'],
        'store_id': store['id'],
        'store_visit_id': null,
        'photo_path': '${rep['id']}/demo-rak-$i.jpg',
        'summary': 'Rak terisi sekitar ${70 + i * 5}%. Rexona terlihat rapi, tetapi Dove Deo kosong di baris kedua.',
        'analysis': cannedShelfAnalysis(),
        'model': 'demo',
        'created_at': isoUtc(at(i, 11, 30)),
      };
      t('shelf_checks').add(check);
      if (i < 2) {
        t('shelf_check_actions').add({
          'id': uuid(),
          'shelf_check_id': check['id'],
          'employee_id': rep['id'],
          'actions': ['filled_gap', 'rearranged'],
          'note': 'Sudah diisi ulang dari gudang belakang.',
          'created_at': isoUtc(at(i, 12, 0)),
          'updated_at': isoUtc(at(i, 12, 0)),
        });
      }
    }

    // Laporan eksekusi kampanye
    final monthStart = DateTime.utc(wib.year, wib.month, 1);
    for (var i = 0; i < 5; i++) {
      final rep = reps[i % reps.length];
      final camp = camps[i % camps.length];
      final report = {
        'id': uuid(),
        'employee_id': rep['id'],
        'store_id': stores[assignTo[rep]!.first]['id'],
        'campaign_id': camp['id'],
        'report_month': dateOnly(monthStart),
        'created_at': isoUtc(at(i, 13, 0)),
      };
      t('execution_reports').add(report);
      for (final slot in camp['photo_slots'] as List) {
        t('execution_photos').add({
          'id': uuid(),
          'report_id': report['id'],
          'slot_label': slot,
          'photo_path': '${rep['id']}/demo-eksekusi.jpg',
          'created_at': isoUtc(at(i, 13, 0)),
        });
      }
    }

    // Cuti / izin
    t('leave_requests').addAll([
      {
        'id': uuid(),
        'employee_id': reps[1]['id'],
        'leave_type': 'sick',
        'start_date': dateOnly(wib.add(const Duration(days: 1))),
        'end_date': dateOnly(wib.add(const Duration(days: 2))),
        'reason': 'Demam dan flu, ada surat dokter.',
        'status': 'pending',
        'reviewed_by': null,
        'reviewed_at': null,
        'created_at': isoUtc(at(0, 8, 0)),
        'updated_at': isoUtc(at(0, 8, 0)),
      },
      {
        'id': uuid(),
        'employee_id': reps[2]['id'],
        'leave_type': 'leave',
        'start_date': dateOnly(wib.add(const Duration(days: 8))),
        'end_date': dateOnly(wib.add(const Duration(days: 9))),
        'reason': 'Acara keluarga di luar kota.',
        'status': 'pending',
        'reviewed_by': null,
        'reviewed_at': null,
        'created_at': isoUtc(at(1, 9, 0)),
        'updated_at': isoUtc(at(1, 9, 0)),
      },
      {
        'id': uuid(),
        'employee_id': reps[0]['id'],
        'leave_type': 'permit',
        'start_date': dateOnly(wib.subtract(const Duration(days: 12))),
        'end_date': dateOnly(wib.subtract(const Duration(days: 12))),
        'reason': 'Mengurus perpanjangan SIM.',
        'status': 'approved',
        'reviewed_by': mgr['id'],
        'reviewed_at': isoUtc(at(13, 10, 0)),
        'created_at': isoUtc(at(14, 9, 0)),
        'updated_at': isoUtc(at(13, 10, 0)),
      },
    ]);

    // Wawasan AI terakhir + pemakaian
    t('ai_insights').add({
      'id': uuid(),
      'created_by': admin['id'],
      'period_days': 7,
      'insight': cannedInsight(7, 'Rexona Men Deodorant Roll On 45ml', 'Indomie Cabe Ijo'),
      'data_summary': {},
      'model': 'demo',
      'created_at': isoUtc(at(1, 17, 0)),
    });
    for (var i = 0; i < 3; i++) {
      t('ai_usage').add({
        'id': i + 1,
        'created_at': isoUtc(at(i, 16, 0)),
        'user_id': admin['id'],
        'fn': i.isEven ? 'shelf-check' : 'sales-insights',
        'model': 'demo',
        'input_tokens': 3200,
        'output_tokens': 1400,
        'cost_usd': 0.0306,
      });
    }
  }

  static Map<String, dynamic> cannedShelfAnalysis() => {
        'photo_quality': {'usable': true, 'issue': null},
        'shelf': {
          'category': 'Deodoran dan perawatan tubuh',
          'total_facings': 48,
          'fullness_pct': 78,
          'our_share_pct': 41,
          'summary': 'Rak cukup penuh. Produk kita menempati sekitar 41% facing.',
        },
        'products': [
          {'name': 'Rexona Men Roll On 45ml', 'brand': 'Rexona', 'status': 'ok', 'facings': 8, 'share_pct': 17, 'shelf_row': 'baris 2', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': 21900, 'promo': false}, 'confidence': 'high', 'note': 'Tertata rapi, label harga terlihat.'},
          {'name': 'Dove Deo Original 50ml', 'brand': 'Dove', 'status': 'low', 'facings': 3, 'share_pct': 6, 'shelf_row': 'baris 2', 'is_focus_brand': true, 'price_tag': {'seen': false, 'price_idr': null, 'promo': false}, 'confidence': 'medium', 'note': 'Stok menipis, label harga tidak terlihat.'},
          {'name': 'Rexona Women Spray 150ml', 'brand': 'Rexona', 'status': 'out', 'facings': 0, 'share_pct': 0, 'shelf_row': 'baris 3', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': 32900, 'promo': true}, 'confidence': 'medium', 'note': 'Slot kosong, label promo masih terpasang.'},
        ],
        'gaps': [
          {'location': 'baris ketiga, kiri', 'description': 'Slot kosong selebar kira-kira 4 facing.', 'likely_product': 'Rexona Women Spray 150ml'},
        ],
        'competitors': [
          {'brand': 'Nivea', 'facings': 9, 'share_pct': 19, 'note': 'Menempati posisi setinggi mata.'},
        ],
        'placement_issues': [
          {'issue': 'Label harga hilang', 'detail': 'Dove Deo tidak punya label harga di rak.'},
        ],
        'analysis': [
          {'title': 'Produk kita sudah dominan', 'detail': 'Rexona memegang porsi facing terbesar di rak ini.', 'evidence': '20 dari 48 facing'},
          {'title': 'Ada slot kosong', 'detail': 'Satu slot besar kosong di baris ketiga.', 'evidence': '1 slot, sekitar 4 facing'},
        ],
        'key_actions': [
          {'priority': 1, 'action': 'Ambil stok Rexona Women Spray dari gudang dan isi slot kosong di baris ketiga.', 'product': 'Rexona Women Spray 150ml', 'why': 'Slot kosong membuat penjualan hilang dan label promo terlihat sia-sia.', 'urgency': 'now', 'owner': 'rep'},
          {'priority': 2, 'action': 'Pasang label harga untuk Dove Deo.', 'product': 'Dove Deo Original 50ml', 'why': 'Pembeli sulit membandingkan harga tanpa label.', 'urgency': 'this_visit', 'owner': 'rep'},
          {'priority': 3, 'action': 'Minta tambahan ruang rak setinggi mata ke pengelola toko.', 'product': null, 'why': 'Nivea memakai posisi terbaik.', 'urgency': 'next_visit', 'owner': 'manager'},
        ],
        'restock_priority': ['Rexona Women Spray 150ml', 'Dove Deo Original 50ml'],
        'summary': 'Rak cukup penuh dan produk kita dominan. Satu slot Rexona Women Spray kosong dan label harga Dove Deo hilang.',
        'limits': [
          'Stok di gudang belakang tidak terlihat dari foto.',
          'Baris paling bawah terpotong di foto.',
        ],
      };

  static Map<String, dynamic> cannedInsight(int days, String topProduct, String second) => {
        'headline': 'Penjualan $days hari terakhir stabil. $topProduct paling laris, tetapi ada risiko stok habis di beberapa toko.',
        'findings': [
          {'title': '$topProduct terlaris', 'detail': 'Produk ini terjual paling banyak di hampir semua toko yang dikunjungi.', 'evidence': 'Total unit tertinggi dari semua laporan penjualan'},
          {'title': 'Harga promo muncul di beberapa toko', 'detail': 'Ada laporan harga promo untuk produk yang sama di toko berbeda.', 'evidence': 'Beberapa laporan harga bertanda promo'},
          {'title': '$second perlu perhatian', 'detail': 'Penjualan naik turun antar hari, kemungkinan karena stok.', 'evidence': 'Selisih unit antar hari cukup lebar'},
        ],
        'restock_risks': [
          {'product': 'Rexona Women Spray 150ml', 'stores': ['Indomaret Kemang Raya', 'Alfamart Cipete'], 'why': 'Slot kosong di Cek Rak dan ada permintaan kirim ulang dari sales.'},
        ],
        'price_notes': [
          {'text': 'Harga Dove Deo bervariasi antar toko, selisih sampai Rp 3.000.'},
        ],
        'actions': [
          {'action': 'Kirim ulang stok Rexona Women Spray ke dua toko di atas.', 'who': 'manager', 'why': 'Mencegah slot kosong berkepanjangan.'},
          {'action': 'Pasang label harga di rak Dove Deo.', 'who': 'rep', 'why': 'Harga tidak terlihat di beberapa toko.'},
        ],
        'data_gaps': [
          {'text': 'Belum ada data penjualan dari beberapa toko Bandung.'},
        ],
      };
}
