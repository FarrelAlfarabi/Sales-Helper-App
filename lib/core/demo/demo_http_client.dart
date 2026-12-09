import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'demo_data.dart';

/// Server palsu untuk mode demo. Dipasang sebagai http client milik
/// supabase_flutter, jadi semua layar tetap memakai kode Supabase yang asli
/// dan tidak tahu bahwa tidak ada server. Meniru bagian yang dipakai aplikasi:
/// login, PostgREST (select/filter/urut/embed/insert/update/upsert/delete),
/// RPC, penyimpanan foto, dan tiga fungsi Edge. Data hanya hidup di memori
/// tab ini dan hilang saat halaman dimuat ulang.
class DemoHttpClient extends http.BaseClient {
  DemoHttpClient() : db = DemoData();

  final DemoData db;

  static const _expiry = 4102444800; // tahun 2100

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = await request.finalize().toBytes();
    http.StreamedResponse res;
    try {
      res = await _route(request, body);
    } catch (e) {
      res = _json(500, {'message': 'Demo error: $e'});
    }
    // postgrest membaca response.request, jadi harus diisi.
    return http.StreamedResponse(res.stream, res.statusCode,
        contentLength: res.contentLength,
        request: request,
        headers: res.headers);
  }

  // ---------------------------------------------------------------- router
  Future<http.StreamedResponse> _route(
      http.BaseRequest req, List<int> bytes) async {
    final path = req.url.path;
    final method = req.method.toUpperCase();
    if (method == 'OPTIONS') return _json(200, {});
    if (path.startsWith('/auth/v1/')) {
      return _auth(req, path.substring(9), method, bytes);
    }
    if (path.startsWith('/rest/v1/rpc/')) {
      return _rpc(path.substring(13), req);
    }
    if (path.startsWith('/rest/v1/')) {
      return _rest(req, path.substring(9), method, bytes);
    }
    if (path.startsWith('/storage/v1/')) {
      return _storage(req, path.substring(12), method, bytes);
    }
    if (path.startsWith('/functions/v1/')) {
      return _function(req, path.substring(14), bytes);
    }
    return _json(404, {'message': 'Tidak ada: $path'});
  }

  // ------------------------------------------------------------------ auth
  Map<String, dynamic>? _userByEmail(String email) {
    for (final u in db.users) {
      if ((u['email'] as String).toLowerCase() == email.toLowerCase()) return u;
    }
    return null;
  }

  Map<String, dynamic>? _userById(String? id) {
    for (final u in db.users) {
      if (u['id'] == id) return u;
    }
    return null;
  }

  String _b64(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');

  Map<String, dynamic> _userJson(Map<String, dynamic> u) => {
        'id': u['id'],
        'aud': 'authenticated',
        'role': 'authenticated',
        'email': u['email'],
        'email_confirmed_at': '2026-01-01T00:00:00Z',
        'app_metadata': {'provider': 'email'},
        'user_metadata': {'full_name': u['full_name'], 'role': u['role']},
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      };

  Map<String, dynamic> _session(Map<String, dynamic> u) {
    final jwt = '${_b64({'alg': 'HS256', 'typ': 'JWT'})}.${_b64({
          'sub': u['id'],
          'email': u['email'],
          'role': 'authenticated',
          'aud': 'authenticated',
          'exp': _expiry,
        })}.demo';
    return {
      'access_token': jwt,
      'token_type': 'bearer',
      'expires_in': 31536000,
      'expires_at': _expiry,
      'refresh_token': 'demo-${u['id']}',
      'user': _userJson(u),
    };
  }

  String? _currentUserId(http.BaseRequest req) {
    final h = req.headers['Authorization'] ?? req.headers['authorization'];
    if (h == null || !h.startsWith('Bearer ')) return null;
    final parts = h.substring(7).split('.');
    if (parts.length < 2) return null;
    try {
      final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      return payload['sub'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<http.StreamedResponse> _auth(
      http.BaseRequest req, String sub, String method, List<int> bytes) async {
    final body = bytes.isEmpty ? {} : jsonDecode(utf8.decode(bytes));
    if (sub.startsWith('token')) {
      final grant = req.url.queryParameters['grant_type'];
      if (grant == 'refresh_token') {
        final rt = '${body['refresh_token']}';
        final u = rt.startsWith('demo-') ? _userById(rt.substring(5)) : null;
        if (u == null) {
          return _json(400, {
            'error': 'invalid_grant',
            'error_description': 'Invalid Refresh Token',
            'msg': 'Invalid Refresh Token',
          });
        }
        return _json(200, _session(u));
      }
      final u = _userByEmail('${body['email']}'.trim());
      if (u == null) {
        return _json(400, {
          'error': 'invalid_grant',
          'error_description': 'Invalid login credentials',
          'msg': 'Invalid login credentials',
          'error_code': 'invalid_credentials',
        });
      }
      return _json(200, _session(u));
    }
    if (sub.startsWith('user')) {
      final u = _userById(_currentUserId(req));
      if (u == null) return _json(401, {'msg': 'Tidak masuk', 'error_code': 'no_authorization'});
      return _json(200, _userJson(u)); // termasuk ganti kata sandi (diabaikan)
    }
    if (sub.startsWith('logout')) return _empty(204);
    return _json(404, {'msg': 'Tidak ada: $sub'});
  }

  // ------------------------------------------------------------------- rpc
  Future<http.StreamedResponse> _rpc(String name, http.BaseRequest req) async {
    if (name == 'list_staff_for_import') {
      final rows = [
        for (final u in db.users)
          {
            'id': u['id'],
            'email': u['email'],
            'full_name': u['full_name'],
            'role': u['role'],
          },
      ];
      return _json(200, rows);
    }
    return _json(404, {'message': 'Fungsi tidak ada: $name'});
  }

  // ------------------------------------------------------------------ rest
  static const _reserved = {'select', 'order', 'limit', 'offset', 'on_conflict', 'columns'};

  // nama embed -> (tabel tujuan, kolom di tabel ini, banyak?)
  static const _toOne = {
    'stores': 'store_id',
    'profiles': 'employee_id',
    'campaigns': 'campaign_id',
  };
  static const _toMany = {
    'execution_photos': ['report_id'],
    'shelf_check_actions': ['shelf_check_id'],
  };

  Future<http.StreamedResponse> _rest(http.BaseRequest req, String table,
      String method, List<int> bytes) async {
    if (!db.tables.containsKey(table)) {
      return _json(404, {'code': '42P01', 'message': 'Tabel tidak ada: $table'});
    }
    final q = req.url.queryParametersAll;
    final prefer = (req.headers['Prefer'] ?? req.headers['prefer'] ?? '');
    final accept = (req.headers['Accept'] ?? req.headers['accept'] ?? '');
    final wantsRows = prefer.contains('return=representation');
    final single = accept.contains('vnd.pgrst.object');
    final select = q['select']?.first;
    final rows = db.t(table);

    List<Map<String, dynamic>> matching() =>
        rows.where((r) => _matches(r, q)).toList();

    if (method == 'GET' || method == 'HEAD') {
      var res = matching();
      _order(res, q['order']?.first);
      final total = res.length;
      final off = int.tryParse(q['offset']?.first ?? '') ?? 0;
      final lim = int.tryParse(q['limit']?.first ?? '');
      if (off > 0) res = res.skip(off).toList();
      if (lim != null) res = res.take(lim).toList();
      final out = [for (final r in res) _project(r, select)];
      final headers = <String, String>{
        'content-range': out.isEmpty ? '*/$total' : '$off-${off + out.length - 1}/$total',
      };
      if (method == 'HEAD') return _empty(200, headers);
      return _rowsResponse(out, single, 200, headers);
    }

    final data = bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes));

    if (method == 'POST') {
      final list = data is List
          ? [for (final d in data) Map<String, dynamic>.from(d as Map)]
          : [Map<String, dynamic>.from(data as Map)];
      final upsert = prefer.contains('resolution=');
      final conflict = (q['on_conflict']?.first ?? '').split(',').where((c) => c.isNotEmpty).toList();
      final saved = <Map<String, dynamic>>[];
      for (final item in list) {
        Map<String, dynamic>? existing;
        if (upsert && conflict.isNotEmpty) {
          for (final r in rows) {
            if (conflict.every((c) => '${r[c]}' == '${item[c]}')) {
              existing = r;
              break;
            }
          }
        }
        if (existing != null) {
          existing.addAll(item);
          existing['updated_at'] = DemoData.isoUtc(DateTime.now());
          saved.add(existing);
          continue;
        }
        final err = _prepareInsert(table, item, req);
        if (err != null) return _json(err.$1, err.$2);
        rows.add(item);
        saved.add(item);
      }
      if (!wantsRows) return _empty(201);
      final out = [for (final r in saved) _project(r, select)];
      return _rowsResponse(out, single, 201, const {});
    }

    if (method == 'PATCH') {
      final res = matching();
      for (final r in res) {
        r.addAll(Map<String, dynamic>.from(data as Map));
        if (r.containsKey('updated_at')) {
          r['updated_at'] = DemoData.isoUtc(DateTime.now());
        }
        if (table == 'leave_requests' && data['status'] != null) {
          r['reviewed_by'] ??= _currentUserId(req);
          r['reviewed_at'] ??= DemoData.isoUtc(DateTime.now());
        }
      }
      if (!wantsRows) return _empty(204);
      return _rowsResponse([for (final r in res) _project(r, select)], single, 200, const {});
    }

    if (method == 'DELETE') {
      final res = matching();
      rows.removeWhere((r) => res.contains(r));
      if (!wantsRows) return _empty(204);
      return _rowsResponse([for (final r in res) _project(r, select)], single, 200, const {});
    }
    return _json(405, {'message': 'Metode tidak didukung'});
  }

  /// Isi nilai bawaan dan jalankan aturan sederhana yang di server asli
  /// dikerjakan trigger. Mengembalikan (status, body) bila ditolak.
  (int, Map<String, dynamic>)? _prepareInsert(
      String table, Map<String, dynamic> r, http.BaseRequest req) {
    final now = DemoData.isoUtc(DateTime.now());
    final me = _currentUserId(req);
    if (table != 'ai_usage') r.putIfAbsent('id', () => db.uuid());
    if (table == 'ai_usage') r.putIfAbsent('id', () => db.t(table).length + 1);
    r.putIfAbsent('created_at', () => now);
    if (r.containsKey('updated_at') == false &&
        const {'stores', 'attendance_records', 'store_visits', 'leave_requests', 'shelf_check_actions'}
            .contains(table)) {
      r['updated_at'] = now;
    }
    switch (table) {
      case 'stores':
        r.putIfAbsent('is_active', () => true);
        r.putIfAbsent('geofence_radius_meters', () => 100);
        if (db.t('stores').any((s) => '${s['code']}'.toLowerCase() == '${r['code']}'.toLowerCase())) {
          return (409, {'code': '23505', 'message': 'duplicate key value violates unique constraint "stores_code_key"'});
        }
      case 'campaigns':
        r.putIfAbsent('is_active', () => true);
        if (db.t('campaigns').any((s) => s['name'] == r['name'])) {
          return (409, {'code': '23505', 'message': 'duplicate key value violates unique constraint'});
        }
      case 'attendance_records':
        r.putIfAbsent('clock_in_at', () => now);
      case 'store_visits':
        r.putIfAbsent('visit_started_at', () => now);
        r.putIfAbsent('restock_requested', () => false);
        final s = db.t('stores').where((s) => s['id'] == r['store_id']).firstOrNull;
        if (s != null) {
          final d = _meters(
              (r['check_in_latitude'] as num).toDouble(),
              (r['check_in_longitude'] as num).toDouble(),
              (s['latitude'] as num).toDouble(),
              (s['longitude'] as num).toDouble());
          r['distance_from_store_meters'] = d;
          r['is_within_geofence'] = d <= (s['geofence_radius_meters'] as num);
        }
      case 'leave_requests':
        r.putIfAbsent('status', () => 'pending');
      case 'sales_reports':
        r.putIfAbsent('sale_date', () => DemoData.dateOnly(DateTime.now()));
      case 'price_reports':
        r.putIfAbsent('is_promo', () => false);
      case 'products':
        r.putIfAbsent('is_active', () => true);
      case 'profiles':
        r.putIfAbsent('is_active', () => true);
    }
    if (me != null && const {'ai_insights'}.contains(table)) {
      r.putIfAbsent('created_by', () => me);
    }
    return null;
  }

  double _meters(double la1, double lo1, double la2, double lo2) {
    const r = 6371000.0;
    double rad(double d) => d * pi / 180;
    final a = pow(sin(rad(la2 - la1) / 2), 2) +
        cos(rad(la1)) * cos(rad(la2)) * pow(sin(rad(lo2 - lo1) / 2), 2);
    return 2 * r * asin(sqrt(a));
  }

  // --------------------------------------------------------------- filters
  bool _matches(Map<String, dynamic> row, Map<String, List<String>> q) {
    for (final e in q.entries) {
      if (_reserved.contains(e.key)) continue;
      for (final v in e.value) {
        if (e.key == 'or') {
          if (!_orMatch(row, v)) return false;
        } else if (e.key == 'and') {
          continue;
        } else if (!_test(row[e.key], v)) {
          return false;
        }
      }
    }
    return true;
  }

  bool _orMatch(Map<String, dynamic> row, String expr) {
    var s = expr.trim();
    if (s.startsWith('(') && s.endsWith(')')) s = s.substring(1, s.length - 1);
    for (final part in _splitTop(s)) {
      final i = part.indexOf('.');
      if (i < 0) continue;
      final col = part.substring(0, i);
      if (_test(row[col], part.substring(i + 1))) return true;
    }
    return false;
  }

  List<String> _splitTop(String s) {
    final out = <String>[];
    var depth = 0, start = 0;
    var inQuote = false;
    for (var i = 0; i < s.length; i++) {
      final c = s[i];
      if (c == '"') inQuote = !inQuote;
      if (inQuote) continue;
      if (c == '(') depth++;
      if (c == ')') depth--;
      if (c == ',' && depth == 0) {
        out.add(s.substring(start, i));
        start = i + 1;
      }
    }
    out.add(s.substring(start));
    return out;
  }

  String _unquote(String s) =>
      s.length >= 2 && s.startsWith('"') && s.endsWith('"') ? s.substring(1, s.length - 1) : s;

  bool _test(dynamic cell, String filter) {
    var neg = false;
    var f = filter;
    if (f.startsWith('not.')) {
      neg = true;
      f = f.substring(4);
    }
    final i = f.indexOf('.');
    if (i < 0) return true;
    final op = f.substring(0, i);
    final raw = _unquote(f.substring(i + 1));
    bool res;
    switch (op) {
      case 'is':
        res = raw == 'null' ? cell == null : '$cell' == raw;
      case 'eq':
        res = _cmp(cell, raw) == 0;
      case 'neq':
        res = _cmp(cell, raw) != 0;
      case 'gt':
        res = cell != null && _cmp(cell, raw) > 0;
      case 'gte':
        res = cell != null && _cmp(cell, raw) >= 0;
      case 'lt':
        res = cell != null && _cmp(cell, raw) < 0;
      case 'lte':
        res = cell != null && _cmp(cell, raw) <= 0;
      case 'in':
        var l = raw;
        if (l.startsWith('(') && l.endsWith(')')) l = l.substring(1, l.length - 1);
        res = _splitTop(l).map(_unquote).any((x) => _cmp(cell, x) == 0);
      case 'like' || 'ilike':
        final pat = RegExp('^${RegExp.escape(raw).replaceAll('%', '.*')}\$', caseSensitive: op == 'like');
        res = cell != null && pat.hasMatch('$cell');
      case 'cs':
        res = cell is List && cell.map((e) => '$e').contains(raw.replaceAll(RegExp(r'[{}]'), ''));
      default:
        res = true;
    }
    return neg ? !res : res;
  }

  int _cmp(dynamic cell, String raw) {
    if (cell == null) return 1;
    if (cell is bool) return '$cell' == raw ? 0 : 1;
    if (cell is num) {
      final n = num.tryParse(raw);
      return n == null ? 1 : cell.compareTo(n);
    }
    return '$cell'.compareTo(raw);
  }

  void _order(List<Map<String, dynamic>> rows, String? order) {
    if (order == null || order.isEmpty) return;
    final keys = order.split(',').map((p) {
      final bits = p.split('.');
      return (bits[0], !bits.contains('desc'));
    }).toList();
    rows.sort((a, b) {
      for (final (col, asc) in keys) {
        final x = a[col], y = b[col];
        int c;
        if (x == null && y == null) {
          c = 0;
        } else if (x == null) {
          c = 1;
        } else if (y == null) {
          c = -1;
        } else if (x is num && y is num) {
          c = x.compareTo(y);
        } else {
          c = '$x'.toLowerCase().compareTo('$y'.toLowerCase());
        }
        if (c != 0) return asc ? c : -c;
      }
      return 0;
    });
  }

  // ------------------------------------------------------------ projection
  Map<String, dynamic> _project(Map<String, dynamic> row, String? select) {
    if (select == null || select.trim().isEmpty || select.trim() == '*') {
      return Map<String, dynamic>.from(row);
    }
    final out = <String, dynamic>{};
    for (final part in _splitTop(select)) {
      final p = part.trim();
      if (p.isEmpty) continue;
      if (p == '*') {
        out.addAll(row);
        continue;
      }
      final paren = p.indexOf('(');
      if (paren < 0) {
        out[p] = row[p];
        continue;
      }
      var name = p.substring(0, paren);
      final inner = p.substring(paren + 1, p.lastIndexOf(')'));
      name = name.split('!').first.trim();
      if (_toOne.containsKey(name)) {
        final fk = row[_toOne[name]] ?? (name == 'profiles' ? row['created_by'] : null);
        final target = db.t(name).where((t) => t['id'] == fk).firstOrNull;
        out[name] = target == null ? null : _project(target, inner);
      } else if (_toMany.containsKey(name)) {
        final col = _toMany[name]![0];
        out[name] = [
          for (final c in db.t(name).where((c) => c[col] == row['id'])) _project(c, inner),
        ];
      } else {
        out[name] = null;
      }
    }
    return out;
  }

  http.StreamedResponse _rowsResponse(List<Map<String, dynamic>> rows,
      bool single, int status, Map<String, String> headers) {
    if (single) {
      if (rows.length != 1) {
        return _json(406, {
          'code': 'PGRST116',
          'details': 'The result contains ${rows.length} rows',
          'hint': null,
          'message': 'JSON object requested, multiple (or no) rows returned',
        });
      }
      return _json(status, rows.first, headers);
    }
    return _json(status, rows, headers);
  }

  // --------------------------------------------------------------- storage
  Future<http.StreamedResponse> _storage(http.BaseRequest req, String sub,
      String method, List<int> bytes) async {
    // Foto contoh disajikan dari web/demo/*.jpg. Pakai ../ supaya alamat
    // akhirnya jatuh ke akar situs yang sama (supabaseUrl = alamat situs ini).
    if (sub.startsWith('object/sign/')) {
      final rest = sub.substring('object/sign/'.length);
      if (method == 'POST' && !rest.contains('/')) {
        final body = jsonDecode(utf8.decode(bytes));
        final paths = (body['paths'] as List).map((e) => '$e').toList();
        return _json(200, [
          for (final p in paths) {'error': null, 'path': p, 'signedURL': demoPhotoUrl(p)},
        ]);
      }
      return _json(200, {'signedURL': demoPhotoUrl(rest)});
    }
    if (sub.startsWith('object/') && method != 'GET') {
      final rest = sub.substring('object/'.length);
      return _json(200, {'Key': rest, 'Id': db.uuid()});
    }
    return _json(200, {});
  }

  // ------------------------------------------------------------- functions
  Future<http.StreamedResponse> _function(
      http.BaseRequest req, String name, List<int> bytes) async {
    final body = bytes.isEmpty ? {} : jsonDecode(utf8.decode(bytes));
    final me = _currentUserId(req);
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    switch (name) {
      case 'shelf-check':
        final analysis = DemoData.cannedShelfAnalysis('anlene');
        final row = {
          'id': db.uuid(),
          'employee_id': me,
          'store_id': body['store_id'],
          'store_visit_id': null,
          'photo_path': body['photo_path'],
          'summary': (analysis['summary'] as String),
          'analysis': analysis,
          'model': 'demo',
          'created_at': DemoData.isoUtc(DateTime.now()),
        };
        db.t('shelf_checks').add(row);
        return _json(200, {'shelf_check': row});
      case 'sales-insights':
        final days = (body['days'] as num?)?.toInt() ?? 7;
        final since = DateTime.now().subtract(Duration(days: days));
        final byProduct = <String, int>{};
        for (final s in db.t('sales_reports')) {
          if (DateTime.parse('${s['sale_date']}').isAfter(since)) {
            byProduct.update('${s['product_name']}', (v) => v + (s['units_sold'] as int),
                ifAbsent: () => s['units_sold'] as int);
          }
        }
        final ranked = byProduct.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final top = ranked.isEmpty ? 'Anlene Gold Vanila 600g' : ranked.first.key;
        final second = ranked.length > 1 ? ranked[1].key : 'Anlene Actifit Cokelat 600g';
        final row = {
          'id': db.uuid(),
          'created_by': me,
          'period_days': days,
          'insight': DemoData.cannedInsight(days, top, second),
          'data_summary': {},
          'model': 'demo',
          'created_at': DemoData.isoUtc(DateTime.now()),
        };
        db.t('ai_insights').add(row);
        return _json(200, {'insight': row});
      case 'admin-create-user':
        final email = '${body['email']}'.trim();
        if (_userByEmail(email) != null) {
          return _json(400, {'error': 'Email ini sudah terdaftar.'});
        }
        final u = db.addUser(email, '${body['full_name']}', '${body['role'] ?? 'field_rep'}');
        return _json(200, {'user': {'id': u['id'], 'email': email}});
      case 'admin-manage-user':
        final id = '${body['user_id']}';
        if (id == me && body['action'] != 'reset_password') {
          return _json(400, {'error': 'Tidak bisa mengubah peran atau status akun sendiri.'});
        }
        final p = db.t('profiles').where((r) => r['id'] == id).firstOrNull;
        if (p == null) return _json(404, {'error': 'Karyawan tidak ditemukan.'});
        switch (body['action']) {
          case 'set_role':
            p['role'] = body['role'];
            for (final u in db.users) {
              if (u['id'] == id) u['role'] = body['role'];
            }
          case 'set_active':
            p['is_active'] = body['active'] == true;
          case 'reset_password':
            if ('${body['password'] ?? ''}'.length < 8) {
              return _json(400, {'error': 'Kata sandi minimal 8 karakter.'});
            }
        }
        return _json(200, {'ok': true});
    }
    return _json(404, {'error': 'Fungsi tidak ada: $name'});
  }

  // --------------------------------------------------------------- helpers
  http.StreamedResponse _json(int status, Object body,
      [Map<String, String> headers = const {}]) {
    final bytes = utf8.encode(jsonEncode(body));
    return http.StreamedResponse(Stream.value(bytes), status,
        contentLength: bytes.length,
        headers: {'content-type': 'application/json; charset=utf-8', ...headers});
  }

  http.StreamedResponse _empty(int status, [Map<String, String> headers = const {}]) =>
      http.StreamedResponse(const Stream.empty(), status,
          contentLength: 0, headers: headers);
}

/// Alamat foto contoh untuk sebuah path penyimpanan. Nama file data contoh
/// (mis. `.../demo-rak-anlene.jpg`) dipetakan ke web/demo/<nama>.jpg; path lain
/// (foto yang baru diunggah di demo) memakai foto rak default.
String demoPhotoUrl(String path) {
  final name = path.split('/').last.split('?').first;
  const known = {
    'demo-rak-anlene.jpg', 'demo-rak-kosong.jpg', 'demo-rak-sachet.jpg', 'demo-rak-pesaing.jpg',
    'demo-toko.jpg', 'demo-warung.jpg', 'demo-eksekusi.jpg',
  };
  final file = known.contains(name)
      ? name
      : (name.startsWith('demo-selfie') ? 'demo-selfie.jpg' : 'demo-rak-anlene.jpg');
  return '/../../demo/$file';
}
