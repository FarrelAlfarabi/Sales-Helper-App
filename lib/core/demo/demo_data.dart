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

  static String _stableId(String email) {
    var h = 0x811c9dc5, h2 = 0x01000193;
    for (final c in email.toLowerCase().codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
      h2 = ((h2 ^ c) * 0x0100019d + 7) & 0xffffffff;
    }
    String hex(int v, int n) => v.toRadixString(16).padLeft(n, '0').substring(0, n);
    return '${hex(h, 8)}-0000-4000-8000-${hex(h2, 8)}${hex(h >> 16, 4)}';
  }

  List<Map<String, dynamic>> t(String name) =>
      tables.putIfAbsent(name, () => []);

  Map<String, dynamic> addUser(String email, String name, String role,
      {String? phone}) {
    // Id tetap per email: sesi yang tersimpan di browser masih cocok setelah
    // halaman dimuat ulang (data demo dibuat ulang setiap kali dimuat).
    final id = _stableId(email);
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
    // Hanya produk Anlene (susu tulang dewasa). Pesaing dicatat lewat laporan
    // harga dan Cek Rak, bukan sebagai produk sendiri.
    const productNames = [
      ['Anlene Gold Vanila 600g', 'Anlene'],
      ['Anlene Gold Cokelat 600g', 'Anlene'],
      ['Anlene Gold Vanila 250g', 'Anlene'],
      ['Anlene Actifit Cokelat 600g', 'Anlene'],
      ['Anlene Actifit Vanila 250g', 'Anlene'],
      ['Anlene Actifit Sachet Cokelat 24g', 'Anlene'],
      ['Anlene Gold Sachet Vanila 24g', 'Anlene'],
      ['Anlene Concentrate Siap Minum 200ml', 'Anlene'],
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
      ['Anlene Gold Tulang Kuat', ['Poster di depan toko', 'Display di kasir', 'Wobbler di rak']],
      ['Anlene Actifit Sachet Warung', ['Renteng sachet di depan', 'Rak utama']],
      ['Anlene Planogram Rak Susu Dewasa', ['Foto rak utama']],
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
        // Dewi (akun Sales demo) memulai hari dari awal: belum absen masuk,
        // belum ada kunjungan. Demo selalu dibuka di langkah pertama.
        if (day == 0 && ri == 0) continue;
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
          // Satu kunjungan hari ini sengaja di luar zona supaya Dasbor
          // menunjukkan contoh masalah yang perlu ditindaklanjuti.
          final roll = _rnd.nextInt(10);
          final inside = (today && ri == 1 && hour == 9) ? false : roll > 1;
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
            'photo_url': '${rep['id']}/${isWarung ? 'demo-rak-sachet.jpg' : _shelfPhotos[si % _shelfPhotos.length]}',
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
            'units_sold': 3 + _rnd.nextInt(18),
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
            'price_idr': (_basePrice[p[0]] ?? 50000) + (_rnd.nextInt(5) - 2) * 1500,
            'is_promo': _rnd.nextInt(4) == 0,
            'notes': null,
            'created_at': isoUtc(at(day, 14, 10)),
          });
        }
      }
    }

    // Cek Rak (hasil analisis foto). Tiap foto punya analisis yang cocok
    // dengan isi fotonya (web/demo/demo-rak-*.jpg).
    // Hari ini (i = 0) memakai rak kosong supaya Dasbor menunjukkan masalah.
    const shelfVariants = ['kosong', 'anlene', 'pesaing', 'sachet', 'kosong', 'anlene'];
    for (var i = 0; i < shelfVariants.length; i++) {
      final v = shelfVariants[i];
      // Foto renteng sachet diambil di warung (Toko Sumber Rejeki, toko Dewi).
      final rep = v == 'sachet' ? reps[0] : reps[i % reps.length];
      final store = v == 'sachet'
          ? stores[12]
          : stores[assignTo[rep]![i % assignTo[rep]!.length]];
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
        'created_at': isoUtc(at(i, i == 0 ? 9 : 11, i == 0 ? 40 : 30)),
      };
      t('shelf_checks').add(check);
      if (i == 2 || i == 3) {
        t('shelf_check_actions').add({
          'id': uuid(),
          'shelf_check_id': check['id'],
          'employee_id': rep['id'],
          'actions': ['filled_gap', 'rearranged'],
          'note': i == 2
              ? 'Produk Anlene dirapikan ke depan dan label harga dipasang.'
              : 'Renteng Anlene dipindah ke depan, sejajar dengan Entrasol.',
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
      'insight': cannedInsight(7, 'Anlene Gold Vanila 600g', 'Anlene Actifit Cokelat 600g'),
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

  /// Harga rak contoh (perkiraan, hanya untuk demo).
  static const _basePrice = {
    'Anlene Gold Vanila 600g': 128500,
    'Anlene Gold Cokelat 600g': 128500,
    'Anlene Gold Vanila 250g': 59900,
    'Anlene Actifit Cokelat 600g': 104900,
    'Anlene Actifit Vanila 250g': 47500,
    'Anlene Actifit Sachet Cokelat 24g': 5000,
    'Anlene Gold Sachet Vanila 24g': 6000,
    'Anlene Concentrate Siap Minum 200ml': 9900,
  };

  static const _shelfPhotos = ['demo-rak-anlene.jpg', 'demo-rak-kosong.jpg'];

  static String _executionPhoto(String campaign, String slot) {
    final s = slot.toLowerCase();
    if (s.contains('depan toko')) return 'demo-toko.jpg';
    if (s.contains('renteng')) return 'demo-rak-sachet.jpg';
    if (s.contains('rak')) return 'demo-rak-anlene.jpg';
    return 'demo-eksekusi.jpg';
  }

  static const _visitNotes = <String?>[
    null,
    'Entrasol pasang display ujung rak, promo beli 2 diskon 20%.',
    'HiLo Gold dapat 2 baris setinggi mata, Anlene turun ke baris bawah.',
    'Kepala toko minta poster Anlene Gold baru, yang lama sudah pudar.',
    'Rak susu dewasa rapi, semua label harga Anlene terpasang.',
    'Pembeli lansia tanya Anlene Gold 1 kg, belum ada di toko ini.',
    null,
    'Anlene Actifit Sachet laris, renteng tinggal 1.',
  ];

  static const _restockNotes = [
    'Anlene Actifit Cokelat 600g tinggal 2 kotak, mohon dikirim ulang.',
    'Renteng Anlene Actifit Sachet habis, kirim 3 renteng.',
    'Anlene Gold Vanila 600g kosong di gudang toko.',
  ];

  /// [nama produk pesaing, harga, promo?, catatan]
  static const _competitorPrices = [
    ['Entrasol Gold Vanila 600g (pesaing)', 118000, true, 'Promo beli 2 diskon 20% di display ujung rak.'],
    ['HiLo Gold Vanila 750g (pesaing)', 121500, false, 'Lebih besar 150g dan lebih murah dari Anlene Gold 600g.'],
    ['Entrasol Active Sachet 25g (pesaing)', 4500, false, 'Rp 500 lebih murah dari Anlene Actifit Sachet.'],
    ['HiLo Active Cokelat 250g (pesaing)', 42900, true, 'Gratis botol shaker.'],
  ];

  /// Analisis Cek Rak contoh yang cocok dengan isi foto web/demo/demo-rak-<v>.jpg.
  /// Foto yang diunggah di mode demo memakai varian 'anlene'.
  static Map<String, dynamic> cannedShelfAnalysis([String variant = 'anlene']) =>
      switch (variant) {
        'kosong' => _shelfKosong(),
        'sachet' => _shelfSachet(),
        'pesaing' => _shelfPesaing(),
        _ => _shelfAnlene(),
      };

  static Map<String, dynamic> _shelfAnlene() => {
        'photo_quality': {'usable': true, 'issue': null},
        'shelf': {'category': 'Susu bubuk dewasa', 'total_facings': 60, 'fullness_pct': 95, 'our_share_pct': 45, 'summary': 'Rak susu dewasa penuh. Anlene Gold dan Actifit menguasai baris paling atas (setinggi mata).'},
        'products': [
          {'name': 'Anlene Actifit Cokelat 600g', 'brand': 'Anlene', 'status': 'ok', 'facings': 13, 'share_pct': 22, 'shelf_row': 'baris 1, kanan', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': 104900, 'promo': false}, 'confidence': 'high', 'note': 'Dua lapis penuh dan menghadap depan.'},
          {'name': 'Anlene Gold Vanila 600g', 'brand': 'Anlene', 'status': 'ok', 'facings': 10, 'share_pct': 17, 'shelf_row': 'baris 1, kiri', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': 128500, 'promo': false}, 'confidence': 'high', 'note': 'Tertata rapi, posisi terbaik di rak.'},
          {'name': 'Anlene Gold Vanila 250g', 'brand': 'Anlene', 'status': 'low', 'facings': 4, 'share_pct': 6, 'shelf_row': 'baris 3, kiri', 'is_focus_brand': true, 'price_tag': {'seen': false, 'price_idr': 59900, 'promo': false}, 'confidence': 'medium', 'note': 'Hanya 4 kotak kecil di baris bawah.'},
        ],
        'gaps': [],
        'competitors': [
          {'brand': 'HiLo', 'facings': 15, 'share_pct': 25, 'note': 'Baris 2 kanan dan baris bawah, harga terlihat lebih murah.'},
          {'brand': 'Entrasol', 'facings': 9, 'share_pct': 15, 'note': 'Baris 2 kiri, kemasan biru mencolok.'},
          {'brand': 'Merek lain', 'facings': 9, 'share_pct': 15, 'note': 'Kotak kecil campuran di baris bawah.'},
        ],
        'placement_issues': [
          {'issue': 'Label harga tidak cocok', 'detail': 'Beberapa label kuning di baris 1 tidak sesuai produk di atasnya.'},
        ],
        'analysis': [
          {'title': 'Anlene menguasai posisi setinggi mata', 'detail': 'Seluruh baris atas berisi Anlene Gold dan Actifit.', 'evidence': '23 facing di baris 1'},
          {'title': 'HiLo pesaing terbesar', 'detail': 'HiLo hampir menyamai Anlene di baris 2 dan bawah.', 'evidence': '15 dari 60 facing (25%)'},
          {'title': 'Kemasan 250g kurang', 'detail': 'Anlene Gold 250g hanya 4 kotak, pembeli coba-coba bisa pindah ke HiLo 250g.', 'evidence': '4 facing di baris 3'},
        ],
        'key_actions': [
          {'priority': 1, 'action': 'Cocokkan label harga di baris 1 dengan produk Anlene di atasnya.', 'product': 'Anlene Gold Vanila 600g', 'why': 'Label salah membuat pembeli ragu dan bisa salah bayar di kasir.', 'urgency': 'now', 'owner': 'rep'},
          {'priority': 2, 'action': 'Tambah Anlene Gold Vanila 250g jadi minimal 8 facing di baris 3.', 'product': 'Anlene Gold Vanila 250g', 'why': 'Ukuran kecil adalah pintu masuk pembeli baru.', 'urgency': 'this_visit', 'owner': 'rep'},
          {'priority': 3, 'action': 'Pertahankan baris 1 untuk Anlene saat negosiasi planogram bulan depan.', 'product': null, 'why': 'HiLo dan Entrasol mengincar posisi setinggi mata.', 'urgency': 'next_visit', 'owner': 'manager'},
        ],
        'restock_priority': ['Anlene Gold Vanila 250g'],
        'summary': 'Rak penuh dan Anlene memegang 45% facing, seluruh baris setinggi mata. HiLo pesaing terbesar (25%). Anlene Gold 250g tinggal 4 kotak dan label harga baris 1 perlu dicek.',
        'limits': ['Angka di label harga tidak terbaca jelas dari foto.', 'Stok di gudang belakang tidak terlihat.'],
      };

  static Map<String, dynamic> _shelfKosong() => {
        'photo_quality': {'usable': true, 'issue': 'Foto diambil miring dari samping.'},
        'shelf': {'category': 'Susu bubuk dewasa', 'total_facings': 34, 'fullness_pct': 82, 'our_share_pct': 6, 'summary': 'Slot Anlene di baris tengah hampir kosong, hanya 2 kotak Actifit tersisa. Sisa rak penuh HiLo dan Entrasol.'},
        'products': [
          {'name': 'Anlene Actifit Cokelat 600g', 'brand': 'Anlene', 'status': 'low', 'facings': 2, 'share_pct': 6, 'shelf_row': 'baris 2, tengah', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': 104900, 'promo': false}, 'confidence': 'high', 'note': 'Hanya 2 kotak, slot di antaranya kosong.'},
          {'name': 'Anlene Gold Vanila 600g', 'brand': 'Anlene', 'status': 'out', 'facings': 0, 'share_pct': 0, 'shelf_row': 'baris 2, tengah', 'is_focus_brand': true, 'price_tag': {'seen': true, 'price_idr': null, 'promo': false}, 'confidence': 'medium', 'note': 'Tidak terlihat sama sekali, label harga masih ada.'},
        ],
        'gaps': [
          {'location': 'baris 2, di antara dua kotak Anlene Actifit', 'description': 'Slot kosong selebar kira-kira 3 kotak, label harga kuning masih terpasang.', 'likely_product': 'Anlene Gold Vanila 600g'},
        ],
        'competitors': [
          {'brand': 'HiLo', 'facings': 18, 'share_pct': 53, 'note': 'Penuh di baris atas, kiri baris 2, dan baris bawah.'},
          {'brand': 'Entrasol', 'facings': 14, 'share_pct': 41, 'note': 'Kotak besar di kanan baris 2, langsung di sebelah slot kosong Anlene.'},
        ],
        'placement_issues': [
          {'issue': 'Slot kosong di tengah rak', 'detail': 'Pembeli yang mencari Anlene langsung melihat Entrasol di sebelahnya.'},
        ],
        'analysis': [
          {'title': 'Out of stock Anlene', 'detail': 'Anlene Gold hilang dari rak dan Actifit tinggal 2.', 'evidence': '2 dari 34 facing (6%)'},
          {'title': 'Pesaing siap mengambil penjualan', 'detail': 'HiLo dan Entrasol penuh tepat di kiri dan kanan slot kosong.', 'evidence': '32 facing pesaing'},
        ],
        'key_actions': [
          {'priority': 1, 'action': 'Cek gudang toko dan isi slot kosong dengan Anlene Gold Vanila 600g sekarang.', 'product': 'Anlene Gold Vanila 600g', 'why': 'Setiap hari kosong berarti penjualan pindah ke Entrasol atau HiLo.', 'urgency': 'now', 'owner': 'rep'},
          {'priority': 2, 'action': 'Ajukan kirim ulang Anlene Actifit Cokelat 600g, minimal 1 karton.', 'product': 'Anlene Actifit Cokelat 600g', 'why': 'Tinggal 2 kotak di rak.', 'urgency': 'this_visit', 'owner': 'rep'},
          {'priority': 3, 'action': 'Naikkan stok minimum Anlene di toko ini.', 'product': null, 'why': 'Rak kosong berulang di Cek Rak sebelumnya.', 'urgency': 'next_visit', 'owner': 'manager'},
        ],
        'restock_priority': ['Anlene Gold Vanila 600g', 'Anlene Actifit Cokelat 600g'],
        'summary': 'Anlene hampir habis di rak: Gold kosong dan Actifit tinggal 2 kotak (6% facing). HiLo dan Entrasol penuh tepat di sebelah slot kosong.',
        'limits': ['Stok di gudang toko tidak terlihat dari foto.', 'Baris paling bawah terpotong.'],
      };

  static Map<String, dynamic> _shelfSachet() => {
        'photo_quality': {'usable': true, 'issue': 'Cahaya dari luar membuat bagian kanan agak silau.'},
        'shelf': {'category': 'Renteng sachet susu (warung)', 'total_facings': 30, 'fullness_pct': 90, 'our_share_pct': 47, 'summary': 'Renteng Anlene paling banyak dan paling depan. Entrasol dan HiLo tergantung di tengah.'},
        'products': [
          {'name': 'Anlene Actifit Sachet Cokelat 24g', 'brand': 'Anlene', 'status': 'ok', 'facings': 6, 'share_pct': 20, 'shelf_row': 'renteng kiri depan', 'is_focus_brand': true, 'price_tag': {'seen': false, 'price_idr': 5000, 'promo': false}, 'confidence': 'high', 'note': '3 renteng penuh, posisi paling depan.'},
          {'name': 'Anlene Gold Sachet Vanila 24g', 'brand': 'Anlene', 'status': 'ok', 'facings': 8, 'share_pct': 27, 'shelf_row': 'renteng tengah kiri', 'is_focus_brand': true, 'price_tag': {'seen': false, 'price_idr': 6000, 'promo': false}, 'confidence': 'high', 'note': '4 renteng, kemasan emas mudah terlihat.'},
        ],
        'gaps': [],
        'competitors': [
          {'brand': 'HiLo', 'facings': 7, 'share_pct': 23, 'note': 'Renteng ungu di tengah kanan.'},
          {'brand': 'Entrasol', 'facings': 4, 'share_pct': 13, 'note': '1 renteng di tengah.'},
          {'brand': 'Kopi dan sachet lain', 'facings': 5, 'share_pct': 17, 'note': 'Bukan kategori susu.'},
        ],
        'placement_issues': [
          {'issue': 'Tidak ada label harga', 'detail': 'Warung tidak memasang harga, pembeli bertanya ke pemilik.'},
        ],
        'analysis': [
          {'title': 'Anlene memimpin di warung', 'detail': 'Renteng Anlene Gold dan Actifit paling banyak dan paling depan.', 'evidence': '14 dari 30 sachet terlihat (47%)'},
          {'title': 'HiLo mulai masuk', 'detail': 'Renteng HiLo hampir sebanyak Anlene Actifit.', 'evidence': '7 sachet HiLo'},
        ],
        'key_actions': [
          {'priority': 1, 'action': 'Tambah 1 renteng Anlene Actifit Sachet sebelum akhir pekan.', 'product': 'Anlene Actifit Sachet Cokelat 24g', 'why': 'Sachet laku harian di warung, jangan sampai habis.', 'urgency': 'this_visit', 'owner': 'rep'},
          {'priority': 2, 'action': 'Tempel stiker harga Anlene di dekat renteng.', 'product': null, 'why': 'Pembeli lebih yakin bila harga terlihat.', 'urgency': 'this_visit', 'owner': 'rep'},
        ],
        'restock_priority': ['Anlene Actifit Sachet Cokelat 24g'],
        'summary': 'Di warung, Anlene memimpin dengan 47% sachet terlihat dan posisi paling depan. HiLo mulai mendekat (23%).',
        'limits': ['Isi kotak kecil di etalase kaca tidak terbaca.', 'Stok sachet di dalam warung tidak terlihat.'],
      };

  static Map<String, dynamic> _shelfPesaing() => {
        'photo_quality': {'usable': true, 'issue': null},
        'shelf': {'category': 'Display ujung rak (susu dewasa)', 'total_facings': 70, 'fullness_pct': 100, 'our_share_pct': 0, 'summary': 'Display ujung rak ini sepenuhnya milik Entrasol Gold dengan promo beli 2 diskon 20%.'},
        'products': [
          {'name': 'Anlene Gold Vanila 600g', 'brand': 'Anlene', 'status': 'out', 'facings': 0, 'share_pct': 0, 'shelf_row': 'tidak ada di display', 'is_focus_brand': true, 'price_tag': {'seen': false, 'price_idr': null, 'promo': false}, 'confidence': 'high', 'note': 'Tidak ada produk Anlene di display ini.'},
        ],
        'gaps': [],
        'competitors': [
          {'brand': 'Entrasol', 'facings': 70, 'share_pct': 100, 'note': 'Entrasol Gold, header PROMO beli 2 diskon 20%, wobbler program loyalitas.'},
        ],
        'placement_issues': [
          {'issue': 'Pesaing pegang lokasi strategis', 'detail': 'Ujung rak di lorong utama, dilewati semua pembeli.'},
        ],
        'analysis': [
          {'title': 'Promo agresif Entrasol', 'detail': 'Beli 2 diskon 20% membuat harga per kotak jauh di bawah Anlene Gold 600g.', 'evidence': 'Header display PROMO Beli 2 Diskon 20%'},
          {'title': 'Program loyalitas', 'detail': 'Wobbler mengajak pembeli ikut program poin, mengikat pembeli jangka panjang.', 'evidence': 'Wobbler LOYALTY PROGRAM di tengah display'},
        ],
        'key_actions': [
          {'priority': 1, 'action': 'Laporkan promo Entrasol beli 2 diskon 20% ke manajer area hari ini.', 'product': null, 'why': 'Promo ini bisa menarik pembeli Anlene Gold di toko ini.', 'urgency': 'now', 'owner': 'rep'},
          {'priority': 2, 'action': 'Pastikan rak utama Anlene Gold penuh dan label harganya terlihat.', 'product': 'Anlene Gold Vanila 600g', 'why': 'Pembeli yang membandingkan harus menemukan Anlene dengan mudah.', 'urgency': 'this_visit', 'owner': 'rep'},
          {'priority': 3, 'action': 'Ajukan display ujung rak Anlene Gold untuk periode berikutnya.', 'product': 'Anlene Gold Vanila 600g', 'why': 'Lokasi ini dilewati semua pembeli.', 'urgency': 'next_visit', 'owner': 'manager'},
        ],
        'restock_priority': [],
        'summary': 'Aktivitas pesaing: display ujung rak penuh Entrasol Gold dengan promo beli 2 diskon 20%. Tidak ada Anlene di display ini.',
        'limits': ['Masa berlaku promo tidak terbaca dari foto.'],
      };

  static Map<String, dynamic> cannedInsight(int days, String topProduct, String second) => {
        'headline': 'Penjualan Anlene $days hari terakhir stabil. $topProduct paling laris, tetapi Entrasol sedang promo agresif dan Actifit sering kosong di rak.',
        'findings': [
          {'title': '$topProduct terlaris', 'detail': 'Produk ini terjual paling banyak di hampir semua toko yang dikunjungi.', 'evidence': 'Total unit tertinggi dari semua laporan penjualan'},
          {'title': 'Sachet kuat di warung', 'detail': 'Anlene Actifit Sachet laku di toko kelontong, pembeli membeli eceran.', 'evidence': 'Laporan penjualan Toko Sumber Rejeki'},
          {'title': '$second perlu perhatian', 'detail': 'Penjualan naik turun antar hari, sejalan dengan rak yang kosong di Cek Rak.', 'evidence': 'Selisih unit antar hari cukup lebar'},
        ],
        'restock_risks': [
          {'product': 'Anlene Actifit Cokelat 600g', 'stores': ['Alfamidi Kuningan', 'Superindo Setiabudi'], 'why': 'Rak hampir kosong di Cek Rak dan ada permintaan kirim ulang dari sales.'},
        ],
        'price_notes': [
          {'text': 'Harga Anlene Gold Vanila 600g bervariasi antar toko, selisih sampai Rp 6.000.'},
          {'text': 'Pesaing: Entrasol Gold 600g promo beli 2 diskon 20% lewat display ujung rak di Superindo.'},
          {'text': 'Pesaing: HiLo Gold 750g dijual Rp 4.000 lebih murah dari Anlene Gold 600g di beberapa Alfamart.'},
        ],
        'actions': [
          {'action': 'Kirim ulang stok Anlene Actifit Cokelat 600g ke dua toko di atas.', 'who': 'manager', 'why': 'Mencegah rak kosong berkepanjangan.'},
          {'action': 'Pasang label harga dan wobbler Anlene Gold di rak susu dewasa.', 'who': 'rep', 'why': 'Label hilang di beberapa toko.'},
          {'action': 'Siapkan display ujung rak Anlene Gold untuk menandingi promo Entrasol.', 'who': 'manager', 'why': 'Entrasol memegang lokasi strategis dengan harga promo.'},
        ],
        'data_gaps': [
          {'text': 'Belum ada data penjualan dari beberapa toko Bandung.'},
        ],
      };
}
