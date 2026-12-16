import 'package:flutter/material.dart';

import '../../core/help.dart';
import 'package:latlong2/latlong.dart';

import '../../core/signed_photo.dart';
import '../../core/supabase_client.dart';
import '../../core/zone_map.dart';

/// Manager/admin: store visit history across all employees, with the
/// server-computed geofence flag surfaced directly -- this is the report
/// that actually exercises the "was this employee really there" question.
///
/// SCOPE SHORTCUT: no filtering/pagination, most recent 200 only, no
/// photo display. See PROJECT_NOTES.md.
///
/// Not run on a real device.
class StoreVisitReportScreen extends StatefulWidget {
  const StoreVisitReportScreen({super.key, this.todayOnly = false, this.outsideOnly = false});

  /// Dibuka dari Dasbor: hanya kunjungan hari ini.
  final bool todayOnly;

  /// Dibuka dari Dasbor: hanya kunjungan di luar zona.
  final bool outsideOnly;

  @override
  State<StoreVisitReportScreen> createState() => _StoreVisitReportScreenState();
}

class _StoreVisitReportScreenState extends State<StoreVisitReportScreen> with SafeSetState<StoreVisitReportScreen> {
  List<Map<String, dynamic>> _visits = [];
  bool _loading = true;
  String? _error;
  late bool _today = widget.todayOnly;
  late bool _outside = widget.outsideOnly;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var q = supabase
          .from('store_visits')
          .select(
            'id, visit_started_at, distance_from_store_meters, is_within_geofence, '
            'check_in_latitude, check_in_longitude, store_photo_url, '
            'profiles(full_name), stores(name, code, latitude, longitude, geofence_radius_meters)',
          );
      if (_today) {
        final n = DateTime.now();
        q = q.gte('visit_started_at', DateTime(n.year, n.month, n.day).toUtc().toIso8601String());
      }
      if (_outside) q = q.eq('is_within_geofence', false);
      final rows = await q
          .order('visit_started_at', ascending: false)
          .limit(200);
      setState(() => _visits = List<Map<String, dynamic>>.from(rows));
    } catch (e) {
      setState(() => _error = 'Gagal memuat kunjungan toko: ${friendlyError(e)}');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Laporan kunjungan'),
          actions: const [HelpButton(HelpTopic.visitReport)],
        bottom: const HelpBar(HelpTopic.visitReport),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    FilterChip(
                      label: const Text('Hari ini'),
                      selected: _today,
                      onSelected: (v) {
                        _today = v;
                        _load();
                      },
                    ),
                    FilterChip(
                      label: const Text('Di luar zona saja'),
                      selected: _outside,
                      onSelected: (v) {
                        _outside = v;
                        _load();
                      },
                    ),
                  ]),
                  const SizedBox(height: 8),
                  if (_error != null)
                    Text(_error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  if (_visits.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: Center(
                          child: Text(_today || _outside
                              ? 'Tidak ada kunjungan untuk filter ini.'
                              : 'Belum ada kunjungan toko.')),
                    ),
                  for (final v in _visits)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          v['is_within_geofence'] == true
                              ? Icons.check_circle
                              : Icons.warning,
                          color: v['is_within_geofence'] == true
                              ? Colors.green
                              : Colors.orange,
                        ),
                        title: Text(
                          '${(v['profiles'] as Map?)?['full_name'] ?? 'Karyawan'} di '
                          '${(v['stores'] as Map?)?['name'] ?? 'toko'}',
                        ),
                        subtitle: Text(
                          '${fmtDateTime(v['visit_started_at'])}\n'
                          'Jarak ${(v['distance_from_store_meters'] as num?)?.toStringAsFixed(0) ?? '?'} m dari toko, '
                          '${v['is_within_geofence'] == true ? 'dalam zona' : 'luar zona'}',
                        ),
                        isThreeLine: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => VisitDetailScreen(visit: v)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Visit detail: store photo plus the check-in point against the store's
/// zone circle, like ViewLT's "Zonasi Toko" view.
class VisitDetailScreen extends StatelessWidget {
  const VisitDetailScreen({super.key, required this.visit});
  final Map<String, dynamic> visit;

  @override
  Widget build(BuildContext context) {
    final store = (visit['stores'] as Map?) ?? const {};
    final inside = visit['is_within_geofence'] == true;
    final point = LatLng((visit['check_in_latitude'] as num).toDouble(),
        (visit['check_in_longitude'] as num).toDouble());
    final center = (store['latitude'] != null && store['longitude'] != null)
        ? LatLng((store['latitude'] as num).toDouble(),
            (store['longitude'] as num).toDouble())
        : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Zona toko')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${store['name'] ?? '?'} (${store['code'] ?? ''})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Chip(
            avatar: Icon(inside ? Icons.check_circle : Icons.warning,
                color: inside ? Colors.green : Colors.orange),
            label: Text(inside ? 'Dalam Zona' : 'Luar Zona'),
          ),
          const SizedBox(height: 12),
          ZoneMap(
            point: point,
            zoneCenter: center,
            zoneRadiusMeters:
                (store['geofence_radius_meters'] as num?)?.toDouble(),
            height: 280,
          ),
          const SizedBox(height: 16),
          SignedPhoto(
              bucket: 'store-visit-photos',
              path: visit['store_photo_url'] as String?),
        ],
      ),
    );
  }
}
