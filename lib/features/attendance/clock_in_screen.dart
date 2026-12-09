import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import '../../core/help.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/photo_capture.dart';
import '../../core/supabase_client.dart';

/// Clock in / clock out. Per the reference deck this is selfie + location
/// capture with NO geofence gate -- attendance is a record of where/when
/// someone clocked in, not a "must be at the office" check.
///
/// LOCATION POLICY (see PROJECT_NOTES.md): if location permission is
/// denied or the location service is off, we block the submission
/// entirely rather than silently recording a null/last-known position --
/// a clock-in with no location proves nothing. We do NOT hard-block on
/// poor GPS *accuracy* (common indoors) -- the raw accuracy value is
/// stored so managers can see low-confidence submissions themselves.
///
/// This screen has not been run on a real device -- no Flutter SDK is
/// available in the environment this was written in. Camera/location
/// permission behavior needs verification on actual Android/iOS hardware
/// before this ships.
class ClockInScreen extends StatefulWidget {
  const ClockInScreen({super.key});

  @override
  State<ClockInScreen> createState() => _ClockInScreenState();
}

class _ClockInScreenState extends State<ClockInScreen> with SafeSetState<ClockInScreen> {
  Map<String, dynamic>? _openRecord;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOpenRecord();
  }

  Future<void> _loadOpenRecord() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final userId = supabase.auth.currentUser!.id;
      final rows = await supabase
          .from('attendance_records')
          .select()
          .eq('employee_id', userId)
          .filter('clock_out_at', 'is', null)
          .order('clock_in_at', ascending: false)
          .limit(1);
      setState(() {
        _openRecord = rows.isEmpty ? null : rows.first;
      });
    } catch (e) {
      setState(() => _error = 'Gagal memuat status absensi: ${friendlyError(e)}');
    } finally {
      setState(() => _loading = false);
    }
  }

  /// Throws if permission is denied or location services are off --
  /// no silent fallback to a stale/null position.
  Future<Position> _requireCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Layanan lokasi mati. Aktifkan GPS untuk absen masuk.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Izin lokasi diperlukan untuk absen masuk.');
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  Future<XFile?> _captureSelfie() {
    return PhotoCapture.capture(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
    );
  }

  Future<String> _uploadSelfie(XFile file, String userId) async {
    final bytes = await file.readAsBytes();
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await supabase.storage.from('attendance-selfies').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    // Stored value is the private bucket's object path, not a public URL --
    // callers must request a signed URL to actually view it.
    return path;
  }

  Future<void> _clockIn() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final position = await _requireCurrentPosition();
      final selfie = await _captureSelfie();
      if (selfie == null)
        throw Exception('Foto selfie wajib untuk absen masuk.');

      final userId = supabase.auth.currentUser!.id;
      final selfiePath = await _uploadSelfie(selfie, userId);

      await supabase.from('attendance_records').insert({
        'employee_id': userId,
        'clock_in_latitude': position.latitude,
        'clock_in_longitude': position.longitude,
        'clock_in_accuracy_meters': position.accuracy,
        'clock_in_selfie_url': selfiePath,
      });

      await _loadOpenRecord();
      if (mounted) {
        showToast(context,
            'Absen masuk tercatat pukul ${DateFormat('HH.mm', 'id').format(DateTime.now())}.');
        // Kembali ke Hari ini: langkah berikutnya ada di sana.
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      setState(() => _submitting = false);
    }
  }

  Future<void> _clockOut() async {
    if (_openRecord == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final position = await _requireCurrentPosition();
      final selfie = await _captureSelfie();
      if (selfie == null)
        throw Exception('Foto selfie wajib untuk absen pulang.');

      final userId = supabase.auth.currentUser!.id;
      final selfiePath = await _uploadSelfie(selfie, userId);

      await supabase.from('attendance_records').update({
        'clock_out_at': DateTime.now().toUtc().toIso8601String(),
        'clock_out_latitude': position.latitude,
        'clock_out_longitude': position.longitude,
        'clock_out_accuracy_meters': position.accuracy,
        'clock_out_selfie_url': selfiePath,
      }).eq('id', _openRecord!['id']);

      await _loadOpenRecord();
      if (mounted) {
        showToast(context,
            'Absen pulang tercatat pukul ${DateFormat('HH.mm', 'id').format(DateTime.now())}.');
        // Kembali ke Hari ini: langkah berikutnya ada di sana.
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isClockedIn = _openRecord != null;

    return Scaffold(
      appBar: AppBar(
          title: const Text('Absensi'),
          actions: const [HelpButton(HelpTopic.attendance)],
        bottom: const HelpBar(HelpTopic.attendance),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: colorScheme.outlineVariant),
                    ),
                    color: isClockedIn
                        ? colorScheme.primaryContainer.withAlpha(120)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            isClockedIn ? Icons.check_circle : Icons.schedule,
                            size: 40,
                            color: isClockedIn
                                ? colorScheme.primary
                                : colorScheme.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isClockedIn
                                ? 'Sudah absen masuk'
                                : 'Belum absen masuk',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (isClockedIn) ...[
                            const SizedBox(height: 4),
                            Text(
                              'sejak ${fmtDateTime(_openRecord!['clock_in_at'])}',
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_error != null) ...[
                    Text(_error!, style: TextStyle(color: colorScheme.error)),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: Icon(isClockedIn ? Icons.logout : Icons.login),
                      label: Text(_submitting
                          ? 'Mengirim...'
                          : (isClockedIn ? 'Absen Pulang' : 'Absen Masuk')),
                      onPressed: _submitting
                          ? null
                          : (isClockedIn ? _clockOut : _clockIn),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
