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

  String uuid() {
    final r = Random.secure();
    String h(int n) =>
        List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    return '${h(8)}-${h(4)}-4${h(3)}-${'89ab'[r.nextInt(4)]}${h(3)}-${h(12)}';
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
      ['DEMO-JKT-10', 'Toko Sumber Rejeki', 'Jl. Tebet Timur Dalam, Jakarta Selatan', -6.2330, 106.8560, 50],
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
      reps[0]: [0, 1, 2, 12],
      reps[1]: [3, 4, 5],
      reps[2]: [6, 7, 8],
      reps[3]: [9, 10],
      reps[4]: [11],
      reps[5]: [9, 11],
      admin: [0, 1, 2, 12],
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
        // Sales genap (termasuk Dewi, akun "Karyawan" demo) masih di lapangan
        // hari ini, jadi layar "Hari ini" menunjukkan rencana vs selesai.
        final openToday = today && ri % 2 == 0;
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
          final isWarung = '${s['name']}'.startsWith('Toko');
          final visit = {
            'id': uuid(),
            'employee_id': rep['id'],
            'store_id': s['id'],
            'visit_started_at': isoUtc(started),
            'visit_ended_at': isoUtc(started.add(Duration(minutes: 20 + _rnd.nextInt(25)))),
            'check_in_latitude': s['latitude'],
            'check_in_longitude': s['longitude'],
            'check_in_accuracy_meters': 10.0,
            'store_photo_url':
                '${rep['id']}/${isWarung ? 'demo-warung.jpg' : 'demo-toko.jpg'}',
            'notes': _visitNotes[_rnd.nextInt(_visitNotes.length)],
            'distance_from_store_meters': dist.toDouble(),
            'is_within_geofence': inside,
            'restock_requested': restock,
            'restock_note': restock ? _restockNotes[_rnd.nextInt(_restockNotes.length)] : null,
            'created_at': isoUtc(started),
            'updated_at': isoUtc(started),
          };
          t('store_visits').add(visit);
          t('product_placements').add({
            'id': uuid(),
            'store_visit_id': visit['id'],
            'placement_type': 'main_shelf',
            'photo_url': '${rep['id']}/${_shelfPhotos[si % _shelfPhotos.length]}',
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
        if (day < 5 && (day + ri) % 2 == 0) {
          // Harga pesaing (analisis kompetitor) di toko yang sama.
          final c = _competitorPrices[(ri + day) % _competitorPrices.length];
          t('price_reports').add({
            'id': uuid(),
            'employee_id': rep['id'],
            'store_id': sName,
            'product_name': c[0],
            'price_idr': c[1],
            'is_promo': c[2],
            'notes': c[3],
            'created_at': isoUtc(at(day, 14, 25)),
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

    // Cek Rak (hasil analisis foto). Tiap foto punya analisis yang cocok
    // dengan isi fotonya (web/demo/demo-rak-*.jpg).
    const shelfVariants = ['deo', 'mie', 'pesaing', 'sampo', 'mie', 'deo'];
    for (var i = 0; i < shelfVariants.length; i++) {
      final v = shelfVariants[i];
      final rep = reps[i % reps.length];
      final store = stores[assignTo[rep]![i % assignTo[rep]!.length]];
      final analysis = cannedShelfAnalysis(v);
      final check = {
        'id': uuid(),
        'employee_id': rep['id'],
        'store_id': store['id'],
        'store_visit_id': null,
        'photo_path': '${rep['id']}/demo-rak-$v.jpg',
        'summary': analysis['summary'],
        'analysis': analysis,
        'model': 'demo',
        'created_at': isoUtc(at(i, 11, 30)),
      };
      t('shelf_checks').add(check);
      if (i == 1 || i == 3) {
        t('shelf_check_actions').add({
          'id': uuid(),
          'shelf_check_id': check['id'],
          'employee_id': rep['id'],
          'actions': ['filled_gap', 'rearranged'],
          'note': i == 1
              ? 'Cabe Ijo sudah diisi ulang dari gudang belakang, label harga dipasang.'
              : 'Sudah minta 1 baris setinggi mata ke kepala toko, menunggu jawaban.',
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
          'photo_path': '${rep['id']}/${_executionPhoto('${camp['name']}', '$slot')}',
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

  static const _shelfPhotos = ['demo-rak-deo.jpg', 'demo-rak-mie.jpg', 'demo-rak-sampo.jpg'];

  static String _executionPhoto(String campaign, String slot) {
    final s = slot.toLowerCase();
    if (campaign.startsWith('Indomie')) return 'demo-rak-mie.jpg';
    if (s.contains('depan toko')) return 'demo-toko.jpg';
    if (campaign == 'Internal Campaign' || campaign.startsWith('Dove')) {
      return 'demo-rak-deo.jpg';
    }
    return 'demo-eksekusi.jpg';
  }

  static const _visitNotes = <String?>[
    null,
    'Nivea pasang display promo Rp 19.900 di ujung rak, dekat kasir.',
    'Mie Sedaap ambil 2 baris rak teratas, Indomie turun ke baris tengah.',
    'Kepala toko minta poster Rexona baru, yang lama sudah pudar.',
    'Rak rapi, semua label harga terpasang.',
    'Pantene sedang beli 2 gratis 1, sampo Dove sepi pembeli.',
    null,
    'Indomie Cabe Ijo laris, stok di rak tinggal 1 baris.',
  ];

  static const _restockNotes = [
    'Stok Rexona roll on tinggal 2 pak, mohon dikirim ulang.',
    'Indomie Cabe Ijo kosong di gudang toko, kirim 5 dus.',
    'Dove Deo tinggal 3 pcs di rak, gudang kosong.',
  ];

  /// [nama produk pesaing, harga, promo?, catatan]
  static const _competitorPrices = [
    ['Nivea Men Deep Roll On 50ml (pesaing)', 19900, true, 'Promo display ujung rak, normal Rp 24.500.'],
    ['Mie Sedaap Goreng (pesaing)', 3300, false, 'Lebih murah Rp 200 dari Indomie Mi Goreng.'],
    ['Pantene Shampoo 170ml (pesaing)', 27900, true, 'Promo beli 2 gratis 1.'],
    ['Nivea Women Roll On 50ml (pesaing)', 23900, false, null],
  ];

  /// Analisis Cek Rak contoh yang cocok dengan isi foto web/demo/demo-rak-<v>.jpg.
  /// Foto yang diunggah di mode demo memakai varian 'deo'.
  static Map<String, dynamic> cannedShelfAnalysis([String variant = 'deo']) =>
      switch (variant) {
        'mie' => _shelfMie(),
        'sampo' => _shelfSampo(),
        'pesaing' => _shelfPesaing(),
        _ => _shelfDeo(),
      };

  static Map<String, dynamic> _shelfDeo() => {
        'photo_quality': {'usable': true, 'issue': null},
        'shelf': {
          'category': 'Deodoran dan perawatan tubuh',
          'total_facings': 54,
          'fullness_pct': 88,
          'our_share_pct': 44,
          'summary': 'Rak penuh. Rexona menguasai baris paling atas, Nivea memenuhi baris kedua.',
        },
        'products': [
          {'name': 'Rexona Men Roll On 45ml', 'brand': 'Rexona', 'status': 'ok', 'facings': 21, 'share_pct': 39, 'shelf_row': 'baris 1 (atas)', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': 21900, 'promo': false}, 'confidence': 'high', 'note': 'Satu baris penuh dan tertata rapi.'},
          {'name': 'Dove Deo Original 50ml', 'brand': 'Dove', 'status': 'low', 'facings': 3, 'share_pct': 6, 'shelf_row': 'baris 2, kanan', 'is_focus_brand': true, 'price_tag': {'seen': false, 'price_idr': null, 'promo': false}, 'confidence': 'high', 'note': 'Hanya 3 botol di ujung kanan, label harga tidak terlihat.'},
          {'name': 'Rexona Women Spray 150ml', 'brand': 'Rexona', 'status': 'out', 'facings': 0, 'share_pct': 0, 'shelf_row': 'baris 3, kiri', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': 32900, 'promo': true}, 'confidence': 'medium', 'note': 'Slot kosong, label promo kuning masih tergantung.'},
        ],
        'gaps': [
          {'location': 'baris 3 (spray), paling kiri', 'description': 'Slot kosong selebar kira-kira 3 kaleng.', 'likely_product': 'Rexona Women Spray 150ml'},
        ],
        'competitors': [
          {'brand': 'Nivea', 'facings': 13, 'share_pct': 24, 'note': 'Memenuhi baris 2, posisi setinggi mata.'},
          {'brand': 'Merek spray lain', 'facings': 17, 'share_pct': 31, 'note': 'Baris 3 hampir seluruhnya spray pesaing.'},
        ],
        'placement_issues': [
          {'issue': 'Label harga lepas', 'detail': 'Label kuning di baris 2 menggantung dan menutupi produk.'},
          {'issue': 'Label harga hilang', 'detail': 'Dove Deo tidak punya label harga di rak.'},
        ],
        'analysis': [
          {'title': 'Rexona dominan di baris atas', 'detail': 'Satu baris penuh Rexona Men, mudah terlihat pembeli.', 'evidence': '21 dari 54 facing'},
          {'title': 'Nivea memegang posisi setinggi mata', 'detail': 'Baris 2 adalah posisi terbaik dan hampir semuanya Nivea.', 'evidence': '13 facing Nivea vs 3 Dove'},
          {'title': 'Spray kita kosong', 'detail': 'Slot Rexona Women Spray kosong padahal label promo terpasang.', 'evidence': '1 slot, sekitar 3 facing'},
        ],
        'key_actions': [
          {'priority': 1, 'action': 'Ambil stok Rexona Women Spray dari gudang dan isi slot kosong di baris 3.', 'product': 'Rexona Women Spray 150ml', 'why': 'Slot kosong membuat penjualan hilang dan promo terlihat sia-sia.', 'urgency': 'now', 'owner': 'rep'},
          {'priority': 2, 'action': 'Tambah Dove Deo jadi minimal 6 facing dan pasang label harganya.', 'product': 'Dove Deo Original 50ml', 'why': 'Hanya 3 botol, mudah habis sebelum kunjungan berikutnya.', 'urgency': 'this_visit', 'owner': 'rep'},
          {'priority': 3, 'action': 'Negosiasi setengah baris 2 (setinggi mata) dengan kepala toko.', 'product': null, 'why': 'Nivea memakai posisi terbaik di rak.', 'urgency': 'next_visit', 'owner': 'manager'},
        ],
        'restock_priority': ['Rexona Women Spray 150ml', 'Dove Deo Original 50ml'],
        'summary': 'Rak penuh dan Rexona menguasai baris atas (44% facing kita). Slot Rexona Women Spray kosong, Dove Deo tinggal 3, dan Nivea memegang posisi setinggi mata.',
        'limits': [
          'Stok di gudang belakang tidak terlihat dari foto.',
          'Baris paling bawah (losion) tidak dihitung, beda kategori.',
        ],
      };

  static Map<String, dynamic> _shelfMie() => {
        'photo_quality': {'usable': true, 'issue': null},
        'shelf': {
          'category': 'Mi instan',
          'total_facings': 70,
          'fullness_pct': 95,
          'our_share_pct': 46,
          'summary': 'Rak mi hampir penuh. Indomie kuat di baris tengah dan bawah, Mie Sedaap menguasai baris atas.',
        },
        'products': [
          {'name': 'Indomie Mi Goreng', 'brand': 'Indomie', 'status': 'ok', 'facings': 26, 'share_pct': 37, 'shelf_row': 'baris 2 dan 3', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': 3500, 'promo': false}, 'confidence': 'high', 'note': 'Stok banyak dan tertata rapi.'},
          {'name': 'Indomie Cabe Ijo', 'brand': 'Indomie', 'status': 'low', 'facings': 6, 'share_pct': 9, 'shelf_row': 'baris 2, tengah', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': 3500, 'promo': false}, 'confidence': 'high', 'note': 'Hanya 6 bungkus, ada celah di sebelah kanannya.'},
          {'name': 'Sarimi Goreng', 'brand': 'Sarimi', 'status': 'ok', 'facings': 11, 'share_pct': 16, 'shelf_row': 'baris 1, kanan', 'is_focus_brand': false, 'price_tag': {'seen': true, 'price_idr': 3000, 'promo': false}, 'confidence': 'medium', 'note': 'Bukan merek fokus kampanye.'},
        ],
        'gaps': [
          {'location': 'baris 2, sebelah kanan Cabe Ijo', 'description': 'Celah kecil selebar 1 bungkus.', 'likely_product': 'Indomie Cabe Ijo'},
        ],
        'competitors': [
          {'brand': 'Mie Sedaap', 'facings': 14, 'share_pct': 20, 'note': 'Menguasai baris paling atas sebelah kiri, sangat mencolok.'},
          {'brand': 'Merek lain', 'facings': 8, 'share_pct': 11, 'note': 'Di ujung kiri dan kanan baris bawah.'},
        ],
        'placement_issues': [
          {'issue': 'Kampanye Cabe Ijo kurang menonjol', 'detail': 'Cabe Ijo terjepit di tengah, tidak ada wobbler atau label promo.'},
        ],
        'analysis': [
          {'title': 'Indomie masih memimpin', 'detail': 'Gabungan Mi Goreng dan Cabe Ijo jadi porsi terbesar di rak.', 'evidence': '32 dari 70 facing (46%)'},
          {'title': 'Mie Sedaap di baris atas', 'detail': 'Pesaing mengambil baris yang paling dulu dilihat pembeli.', 'evidence': '14 facing di baris 1'},
          {'title': 'Cabe Ijo perlu dorongan', 'detail': 'Produk kampanye hanya 6 facing dan mulai berkurang.', 'evidence': '6 facing + 1 celah'},
        ],
        'key_actions': [
          {'priority': 1, 'action': 'Isi celah dan tambah Indomie Cabe Ijo jadi 10 facing.', 'product': 'Indomie Cabe Ijo', 'why': 'Produk kampanye bulan ini dan mulai habis.', 'urgency': 'now', 'owner': 'rep'},
          {'priority': 2, 'action': 'Pasang wobbler kampanye Cabe Ijo di baris 2.', 'product': 'Indomie Cabe Ijo', 'why': 'Supaya produk kampanye terlihat di antara Mi Goreng.', 'urgency': 'this_visit', 'owner': 'rep'},
          {'priority': 3, 'action': 'Ajukan rak promo terpisah untuk Cabe Ijo ke kepala toko.', 'product': null, 'why': 'Mie Sedaap menguasai baris atas.', 'urgency': 'next_visit', 'owner': 'manager'},
        ],
        'restock_priority': ['Indomie Cabe Ijo'],
        'summary': 'Indomie memimpin rak mi (46% facing), tetapi Cabe Ijo tinggal 6 bungkus dan Mie Sedaap menguasai baris atas.',
        'limits': [
          'Baris paling bawah terpotong di foto.',
          'Tanggal kedaluwarsa tidak bisa dibaca dari foto.',
        ],
      };

  static Map<String, dynamic> _shelfSampo() => {
        'photo_quality': {'usable': true, 'issue': 'Foto agak miring, rak kiri sebagian tidak terbaca.'},
        'shelf': {
          'category': 'Sampo dan perawatan rambut',
          'total_facings': 48,
          'fullness_pct': 80,
          'our_share_pct': 8,
          'summary': 'Rak sampo dikuasai pesaing. Dove hampir tidak terlihat di rak utama.',
        },
        'products': [
          {'name': 'Dove Shampoo Daily Shine 170ml', 'brand': 'Dove', 'status': 'low', 'facings': 2, 'share_pct': 4, 'shelf_row': 'baris 1 (atas)', 'is_focus_brand': true, 'price_tag': {'seen': false, 'price_idr': null, 'promo': false}, 'confidence': 'medium', 'note': 'Hanya 2 botol di rak paling atas, sulit dijangkau.'},
          {'name': 'Dove Shampoo sachet', 'brand': 'Dove', 'status': 'ok', 'facings': 2, 'share_pct': 4, 'shelf_row': 'renteng gantung', 'is_focus_brand': true, 'price_tag': {'seen': false, 'price_idr': null, 'promo': false}, 'confidence': 'low', 'note': 'Kemungkinan ada di renteng sachet, kurang jelas.'},
        ],
        'gaps': [
          {'location': 'baris 3, kanan', 'description': 'Beberapa slot kosong di antara botol hijau.', 'likely_product': null},
        ],
        'competitors': [
          {'brand': 'Pantene', 'facings': 22, 'share_pct': 46, 'note': 'Botol putih dan hitam memenuhi baris 2 dan 3 (setinggi mata).'},
          {'brand': 'Merek botol hijau', 'facings': 12, 'share_pct': 25, 'note': 'Di sisi kanan baris 2 dan 3.'},
        ],
        'placement_issues': [
          {'issue': 'Dove di posisi terlalu tinggi', 'detail': 'Satu-satunya Dove botol ada di rak atas, di atas jangkauan mata.'},
          {'issue': 'Promo pesaing aktif', 'detail': 'Label kuning di rak Pantene menunjukkan harga khusus.'},
        ],
        'analysis': [
          {'title': 'Pesaing menguasai rak', 'detail': 'Pantene dan merek botol hijau memakai lebih dari 70% facing.', 'evidence': '34 dari 48 facing'},
          {'title': 'Dove hampir tidak ada', 'detail': 'Produk kita hanya 4 facing termasuk sachet.', 'evidence': '8% porsi rak'},
        ],
        'key_actions': [
          {'priority': 1, 'action': 'Pindahkan Dove ke baris 2 dan tambah jadi minimal 6 facing.', 'product': 'Dove Shampoo Daily Shine 170ml', 'why': 'Di rak atas produk tidak terlihat pembeli.', 'urgency': 'this_visit', 'owner': 'rep'},
          {'priority': 2, 'action': 'Foto dan laporkan harga promo Pantene ke manajer.', 'product': null, 'why': 'Bahan untuk menyiapkan promo tandingan.', 'urgency': 'now', 'owner': 'rep'},
          {'priority': 3, 'action': 'Siapkan program display Dove untuk toko ini.', 'product': 'Dove Shampoo Daily Shine 170ml', 'why': 'Porsi rak kita sangat kecil dibanding pesaing.', 'urgency': 'next_visit', 'owner': 'manager'},
        ],
        'restock_priority': ['Dove Shampoo Daily Shine 170ml'],
        'summary': 'Rak sampo dikuasai Pantene (46%). Dove hanya 8% facing dan ada di rak paling atas.',
        'limits': [
          'Rak sebelah kiri terlalu jauh untuk dihitung.',
          'Isi renteng sachet tidak terbaca jelas.',
        ],
      };

  static Map<String, dynamic> _shelfPesaing() => {
        'photo_quality': {'usable': true, 'issue': null},
        'shelf': {
          'category': 'Display ujung rak (deodoran)',
          'total_facings': 64,
          'fullness_pct': 100,
          'our_share_pct': 0,
          'summary': 'Display ujung rak ini sepenuhnya milik Nivea dengan harga promo Rp 19.900.',
        },
        'products': [
          {'name': 'Rexona Men Roll On 45ml', 'brand': 'Rexona', 'status': 'out', 'facings': 0, 'share_pct': 0, 'shelf_row': 'tidak ada di display', 'is_focus_brand': true, 'price_tag': {'seen': false, 'price_idr': null, 'promo': false}, 'confidence': 'high', 'note': 'Tidak ada produk kita di display ini.'},
        ],
        'gaps': [],
        'competitors': [
          {'brand': 'Nivea', 'facings': 64, 'share_pct': 100, 'note': 'Roll on dan spray pria, header PROMO Rp 19.900, wobbler terpasang.'},
        ],
        'placement_issues': [
          {'issue': 'Pesaing pegang lokasi strategis', 'detail': 'Ujung rak di lorong utama, dilewati semua pembeli.'},
        ],
        'analysis': [
          {'title': 'Promo agresif Nivea', 'detail': 'Harga Rp 19.900 lebih murah dari harga normal Rexona Men Roll On (Rp 21.900).', 'evidence': 'Header display PROMO Rp 19.900'},
          {'title': 'Ujung rak dikuasai pesaing', 'detail': 'Seluruh display terisi Nivea, tidak ada ruang untuk merek lain.', 'evidence': '64 dari 64 facing'},
        ],
        'key_actions': [
          {'priority': 1, 'action': 'Laporkan promo Nivea Rp 19.900 ke manajer area hari ini.', 'product': null, 'why': 'Promo pesaing bisa menurunkan penjualan Rexona Men di toko ini.', 'urgency': 'now', 'owner': 'rep'},
          {'priority': 2, 'action': 'Pastikan rak utama Rexona penuh dan label harganya terlihat.', 'product': 'Rexona Men Roll On 45ml', 'why': 'Pembeli yang membandingkan harus menemukan Rexona dengan mudah.', 'urgency': 'this_visit', 'owner': 'rep'},
          {'priority': 3, 'action': 'Ajukan display ujung rak Rexona untuk periode berikutnya.', 'product': 'Rexona Men Roll On 45ml', 'why': 'Lokasi ini dilewati semua pembeli.', 'urgency': 'next_visit', 'owner': 'manager'},
        ],
        'restock_priority': [],
        'summary': 'Aktivitas pesaing: display ujung rak penuh Nivea dengan promo Rp 19.900. Tidak ada produk kita di display ini.',
        'limits': [
          'Masa berlaku promo tidak terbaca dari foto.',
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
          {'text': 'Pesaing: Nivea Men Roll On promo Rp 19.900 lewat display ujung rak, lebih murah Rp 2.000 dari Rexona Men.'},
          {'text': 'Pesaing: Mie Sedaap Goreng Rp 3.300, Rp 200 di bawah Indomie Mi Goreng.'},
        ],
        'actions': [
          {'action': 'Kirim ulang stok Rexona Women Spray ke dua toko di atas.', 'who': 'manager', 'why': 'Mencegah slot kosong berkepanjangan.'},
          {'action': 'Pasang label harga di rak Dove Deo.', 'who': 'rep', 'why': 'Harga tidak terlihat di beberapa toko.'},
          {'action': 'Siapkan display ujung rak Rexona untuk menandingi promo Nivea.', 'who': 'manager', 'why': 'Nivea memegang lokasi strategis dengan harga promo.'},
        ],
        'data_gaps': [
          {'text': 'Belum ada data penjualan dari beberapa toko Bandung.'},
        ],
      };
}
