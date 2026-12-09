import 'package:flutter/material.dart';

import '../sales/bulk_entry.dart';

/// Catat harga rak: semua produk toko dalam satu daftar, satu tombol simpan.
/// Needs migration 20261026100000_price_reports.sql.
class PricingScreen extends StatelessWidget {
  const PricingScreen({super.key, this.initialStoreId});

  /// Toko yang sudah dipilih (dibuka dari alur kunjungan toko).
  final String? initialStoreId;

  @override
  Widget build(BuildContext context) =>
      BulkEntryScreen(mode: BulkMode.price, initialStoreId: initialStoreId);
}
