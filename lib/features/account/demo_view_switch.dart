import 'package:flutter/material.dart';

import '../../core/env.dart';
import '../../core/supabase_client.dart';

const _kDemoAdminEmail = 'demo.admin@zonein.app';
const _kDemoRepEmail = 'tester@zonein.app';

/// Ganti tampilan Admin / Karyawan saat berjalan, tanpa membangun ulang.
///
/// HANYA ada di mode demo (server palsu di memori). Di build asli
/// (Supabase sungguhan) [Env.demoMode] bernilai false, sehingga tombol tidak
/// pernah muncul dan tidak ada jalan bagi karyawan asli untuk naik ke admin.
/// Cara kerjanya: masuk ulang sebagai akun demo lain, jadi aturan peran
/// tetap sama persis dengan akun aslinya.
bool get demoViewSwitchAvailable => Env.demoMode;

bool get _isRepNow =>
    (supabase.auth.currentUser?.email ?? '').toLowerCase() == _kDemoRepEmail;

/// Teks tombol: menunjukkan tampilan tujuan.
String get demoViewSwitchLabel =>
    _isRepNow ? 'Tampilan Admin' : 'Tampilan Karyawan';

Future<void> demoSwitchView(BuildContext context) async {
  if (!Env.demoMode) return; // pengaman ganda
  final target = _isRepNow ? _kDemoAdminEmail : _kDemoRepEmail;
  try {
    await supabase.auth
        .signInWithPassword(email: target, password: Env.autoLoginPassword);
  } catch (e) {
    if (context.mounted) showToast(context, friendlyError(e));
  }
}

/// Halaman pembuka (mode demo): masuk langsung sebagai Admin atau Karyawan.
/// Melempar error bila gagal, supaya halaman pembuka bisa menampilkannya.
Future<void> demoSignInAs({required bool admin}) async {
  if (!Env.demoMode) return; // pengaman ganda: build asli tidak pernah lewat sini
  await supabase.auth.signInWithPassword(
      email: admin ? _kDemoAdminEmail : _kDemoRepEmail,
      password: Env.autoLoginPassword);
}
