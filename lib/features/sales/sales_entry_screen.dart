import 'package:flutter/material.dart';

import 'bulk_entry.dart';

/// Catat penjualan: semua produk toko dalam satu daftar, satu tombol simpan.
/// Data ini yang dibaca Wawasan AI.
class SalesEntryScreen extends StatelessWidget {
  const SalesEntryScreen({super.key, this.initialStoreId});

  /// Toko yang sudah dipilih (dibuka dari alur kunjungan toko).
  final String? initialStoreId;

  @override
  Widget build(BuildContext context) =>
      BulkEntryScreen(mode: BulkMode.sales, initialStoreId: initialStoreId);
}
