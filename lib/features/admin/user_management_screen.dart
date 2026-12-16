import 'package:flutter/material.dart';

import '../../core/help.dart';
import '../../core/supabase_client.dart';

/// Create new employee accounts. Only reachable from the home screen's
/// tile logic when the signed-in email matches the hard-coded admin
/// email, but that's a UI convenience, not the real access control -- the
/// `admin-create-user` Edge Function independently re-checks both that
/// exact email AND role='admin' server-side before creating anything, so
/// this screen being visible/reachable is never itself a security
/// boundary.
///
/// Not run on a real device. The Edge Function it calls has been deployed
/// but not yet exercised with a real request -- first use of this screen
/// IS that test.
class AddEmployeeScreen extends StatefulWidget {
  const AddEmployeeScreen({super.key});

  @override
  State<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends State<AddEmployeeScreen> with SafeSetState<AddEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fullNameController = TextEditingController();
  String _role = 'field_rep';
  bool _submitting = false;
  String? _error;
  String? _successMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
      _successMessage = null;
    });

    try {
      final response = await supabase.functions.invoke(
        'admin-create-user',
        body: {
          'email': _emailController.text.trim(),
          'password': _passwordController.text,
          'full_name': _fullNameController.text.trim(),
          'role': _role,
        },
      );

      final data = response.data;
      if (data is Map && data['error'] != null) {
        setState(() => _error = data['error'] as String);
        return;
      }

      if (mounted) {
        showToast(context,
            'Akun ${_emailController.text.trim()} dibuat sebagai ${kRoleLabels[_role] ?? _role}. Berikan email dan kata sandi sementara kepadanya.');
        Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _successMessage =
            'Akun ${_emailController.text.trim()} dibuat sebagai ${kRoleLabels[_role] ?? _role}.';
        _emailController.clear();
        _passwordController.clear();
        _fullNameController.clear();
        _role = 'field_rep';
      });
    } on FunctionException catch (e) {
      final details = e.details;
      final message = details is Map ? details['error'] : e.reasonPhrase;
      setState(() => _error = adminErrorText(message?.toString(), e.status));
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Tambah karyawan'),
          actions: const [HelpButton(HelpTopic.addUser)],
        bottom: const HelpBar(HelpTopic.addUser),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _fullNameController,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Kata sandi sementara',
                  helperText:
                      'Minimal 8 karakter. Berikan langsung kepada karyawan.',
                ),
                validator: (v) =>
                    (v == null || v.length < 8) ? 'Minimal 8 karakter' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Peran'),
                items: const [
                  DropdownMenuItem(
                      value: 'field_rep', child: Text('Sales')),
                  DropdownMenuItem(value: 'manager', child: Text('Manajer')),
                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                ],
                onChanged: (v) => setState(() => _role = v!),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              if (_successMessage != null) ...[
                const SizedBox(height: 16),
                Text(_successMessage!,
                    style: const TextStyle(color: Colors.green)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: Text(_submitting ? 'Membuat...' : 'Buat akun'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Daftar karyawan: lihat semua akun, tambah akun baru, ubah peran, atur
/// ulang kata sandi, dan nonaktifkan atau aktifkan kembali. Perubahan lewat
/// fungsi server admin-manage-user (perlu kunci layanan), bukan langsung ke
/// tabel, jadi aturan aksesnya sama dengan Tambah karyawan.
class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen>
    with SafeSetState<UserManagementScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _staff = [];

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
      final res = await Future.wait<dynamic>([
        supabase.from('profiles').select('id, full_name, role, is_active, phone').order('full_name'),
        supabase.rpc('list_staff_for_import'),
      ]);
      final emails = {
        for (final r in res[1] as List) '${r['id']}': '${r['email'] ?? ''}',
      };
      setState(() => _staff = [
            for (final p in res[0] as List)
              {...Map<String, dynamic>.from(p as Map), 'email': emails['${p['id']}'] ?? ''},
          ]);
    } catch (e) {
      setState(() => _error = 'Gagal memuat karyawan: ${friendlyError(e)}');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<bool> _call(Map<String, dynamic> body, String done) async {
    try {
      final res = await supabase.functions.invoke('admin-manage-user', body: body);
      final data = res.data;
      if (data is Map && data['error'] != null) {
        if (mounted) showToast(context, adminErrorText('${data['error']}', null));
        return false;
      }
      if (mounted) showToast(context, done);
      await _load();
      return true;
    } on FunctionException catch (e) {
      final d = e.details;
      if (mounted) showToast(context, adminErrorText(d is Map ? d['error']?.toString() : null, e.status));
    } catch (e) {
      if (mounted) showToast(context, friendlyError(e));
    }
    return false;
  }

  Future<void> _changeRole(Map<String, dynamic> p) async {
    final role = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Peran ${p['full_name']}'),
        children: [
          for (final e in kRoleLabels.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, e.key),
              child: Row(children: [
                Icon(e.key == p['role'] ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 20),
                const SizedBox(width: 12),
                Text(e.value),
              ]),
            ),
        ],
      ),
    );
    if (role == null || role == p['role']) return;
    await _call({'action': 'set_role', 'user_id': p['id'], 'role': role},
        'Peran ${p['full_name']} sekarang ${kRoleLabels[role]}.');
  }

  Future<void> _resetPassword(Map<String, dynamic> p) async {
    final c = TextEditingController();
    final pw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Kata sandi baru untuk ${p['full_name']}'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Kata sandi sementara',
            helperText: 'Minimal 8 karakter. Berikan langsung kepada karyawan.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Simpan')),
        ],
      ),
    );
    if (pw == null) return;
    if (pw.length < 8) {
      if (mounted) showToast(context, 'Kata sandi minimal 8 karakter.');
      return;
    }
    await _call({'action': 'reset_password', 'user_id': p['id'], 'password': pw},
        'Kata sandi ${p['full_name']} diganti. Berikan kata sandi baru kepadanya.');
  }

  Future<void> _toggleActive(Map<String, dynamic> p) async {
    final active = p['is_active'] != false;
    final ok = await confirmDialog(context,
        title: active ? 'Nonaktifkan ${p['full_name']}?' : 'Aktifkan lagi ${p['full_name']}?',
        message: active
            ? 'Akun ini tidak bisa masuk lagi. Data absensi dan kunjungannya tetap tersimpan.'
            : 'Akun ini bisa masuk lagi dengan kata sandinya.',
        yes: active ? 'Nonaktifkan' : 'Aktifkan');
    if (!ok) return;
    await _call({'action': 'set_active', 'user_id': p['id'], 'active': !active},
        active ? '${p['full_name']} dinonaktifkan.' : '${p['full_name']} aktif lagi.');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final me = supabase.auth.currentUser?.id;
    final active = _staff.where((p) => p['is_active'] != false).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Karyawan'),
        actions: const [HelpButton(HelpTopic.addUser)],
        bottom: const HelpBar(HelpTopic.addUser),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final made = await Navigator.of(context)
              .push<bool>(MaterialPageRoute(builder: (_) => const AddEmployeeScreen()));
          if (made == true) _load();
        },
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah karyawan'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  if (_error != null) Text(_error!, style: TextStyle(color: cs.error)),
                  Text('$active karyawan aktif dari ${_staff.length}. Ketuk tombol di kanan nama untuk mengubah.',
                      style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  for (final p in _staff)
                    Card(
                      elevation: 0,
                      color: cs.surfaceContainerHighest,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: p['is_active'] == false ? cs.surface : cs.primaryContainer,
                          child: Text('${p['full_name'] ?? '?'}'.trim().isEmpty
                              ? '?'
                              : '${p['full_name']}'.trim()[0].toUpperCase()),
                        ),
                        title: Text('${p['full_name']}${p['id'] == me ? ' (kamu)' : ''}',
                            style: TextStyle(
                                decoration: p['is_active'] == false ? TextDecoration.lineThrough : null)),
                        subtitle: Text([
                          kRoleLabels[p['role']] ?? '${p['role']}',
                          if ('${p['email']}'.isNotEmpty) '${p['email']}',
                          if (p['is_active'] == false) 'Nonaktif',
                        ].join(' · ')),
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Ubah ${p['full_name']}',
                          onSelected: (v) => switch (v) {
                            'role' => _changeRole(p),
                            'password' => _resetPassword(p),
                            _ => _toggleActive(p),
                          },
                          itemBuilder: (_) => [
                            if (p['id'] != me)
                              const PopupMenuItem(value: 'role', child: Text('Ubah peran')),
                            const PopupMenuItem(value: 'password', child: Text('Atur ulang kata sandi')),
                            if (p['id'] != me)
                              PopupMenuItem(
                                  value: 'active',
                                  child: Text(p['is_active'] == false ? 'Aktifkan lagi' : 'Nonaktifkan')),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Pesan error dari fungsi admin (sebagian berbahasa Inggris) dalam bahasa Indonesia.
String adminErrorText(String? raw, int? status) {
  final m = (raw ?? '').toLowerCase();
  if (m.contains('already') && (m.contains('registered') || m.contains('exists'))) {
    return 'Email ini sudah dipakai akun lain.';
  }
  if (m.contains('password') && m.contains('8')) return 'Kata sandi minimal 8 karakter.';
  if (m.contains('are required') || m.contains('is required')) return 'Lengkapi semua kolom dulu.';
  if (m.contains('not authorized') || status == 403) return 'Akunmu tidak punya izin untuk ini.';
  if (m.contains('invalid session') || m.contains('authorization') || status == 401) {
    return 'Sesi habis. Silakan keluar lalu masuk lagi.';
  }
  if (m.contains('invalid') && m.contains('email')) return 'Format email tidak benar.';
  const indo = ['tidak', 'kata sandi', 'peran', 'akun', 'sudah'];
  if (raw != null && indo.any(m.contains)) return raw; // sudah berbahasa Indonesia
  return 'Permintaan gagal. Coba lagi atau hubungi admin.';
}
