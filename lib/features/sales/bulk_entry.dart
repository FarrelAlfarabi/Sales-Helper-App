import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/help.dart';
import '../../core/product_field.dart';
import '../../core/supabase_client.dart';

/// Isian banyak produk sekaligus untuk satu toko: satu baris per produk,
/// satu tombol simpan. Dipakai oleh Input Penjualan dan Harga, supaya sales
/// tidak perlu memilih produk dan menekan simpan berulang-ulang.
enum BulkMode { sales, price }

class BulkEntryScreen extends StatefulWidget {
  const BulkEntryScreen({super.key, required this.mode, this.initialStoreId});

  final BulkMode mode;
  final String? initialStoreId;

  @override
  State<BulkEntryScreen> createState() => _BulkEntryScreenState();
}

class _Row {
  _Row(this.name);
  final String name;
  final value = TextEditingController();
  bool promo = false;
}

class _BulkEntryScreenState extends State<BulkEntryScreen>
    with SafeSetState<BulkEntryScreen> {
  bool get _sales => widget.mode == BulkMode.sales;
  final _extra = TextEditingController();
  List<Map<String, dynamic>> _stores = [];
  List<_Row> _rows = [];
  List<Map<String, dynamic>> _recent = [];
  late String? _storeId = widget.initialStoreId;
  DateTime _date = DateTime.now();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _extra.dispose();
    for (final r in _rows) {
      r.value.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final uid = supabase.auth.currentUser!.id;
      final rows = await supabase
          .from('store_assignments')
          .select('stores(id, name, code)')
          .eq('employee_id', uid)
          .eq('is_active', true);
      final stores = [
        for (final r in rows)
          if (r['stores'] != null) Map<String, dynamic>.from(r['stores'] as Map),
      ];
      final names = <String, String>{};
      try {
        final p = await supabase
            .from('products')
            .select('name')
            .eq('is_active', true)
            .order('name');
        for (final r in p) {
          final n = '${r['name'] ?? ''}'.trim();
          if (n.isNotEmpty) names.putIfAbsent(n.toLowerCase(), () => n);
        }
      } catch (_) {}
      final recent = await supabase
          .from(_sales ? 'sales_reports' : 'price_reports')
          .select(_sales
              ? 'product_name, units_sold, sale_date, stores(name)'
              : 'product_name, price_idr, is_promo, created_at, stores(name)')
          .eq('employee_id', uid)
          .order('created_at', ascending: false)
          .limit(30);
      for (final r in recent) {
        final n = '${r['product_name'] ?? ''}'.trim();
        if (n.isNotEmpty) names.putIfAbsent(n.toLowerCase(), () => n);
      }
      final list = names.values.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      setState(() {
        _stores = stores;
        _recent = List<Map<String, dynamic>>.from(recent).take(10).toList();
        if (!stores.any((s) => s['id'] == _storeId)) _storeId = null;
        _storeId ??= stores.isEmpty ? null : stores.first['id'] as String;
        if (_rows.isEmpty) _rows = [for (final n in list) _Row(n)];
      });
    } catch (e) {
      setState(() => _error = 'Gagal memuat: ${friendlyError(e)}');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _addProduct() {
    final n = _extra.text.trim();
    if (n.isEmpty) return;
    if (!_rows.any((r) => r.name.toLowerCase() == n.toLowerCase())) {
      setState(() => _rows.insert(0, _Row(n)));
    }
    _extra.clear();
  }

  int get _filled =>
      _rows.where((r) => (int.tryParse(r.value.text.trim()) ?? 0) > 0).length;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final uid = supabase.auth.currentUser!.id;
    final data = <Map<String, dynamic>>[];
    for (final r in _rows) {
      final v = int.tryParse(r.value.text.trim().replaceAll('.', '')) ?? 0;
      if (v <= 0) continue;
      data.add(_sales
          ? {
              'employee_id': uid,
              'store_id': _storeId,
              'product_name': r.name,
              'units_sold': v,
              'sale_date': DateFormat('yyyy-MM-dd').format(_date),
            }
          : {
              'employee_id': uid,
              'store_id': _storeId,
              'product_name': r.name,
              'price_idr': v,
              'is_promo': r.promo,
            });
    }
    if (data.isEmpty) {
      setState(() => _error = _sales
          ? 'Isi jumlah terjual minimal untuk satu produk.'
          : 'Isi harga minimal untuk satu produk.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await supabase.from(_sales ? 'sales_reports' : 'price_reports').insert(data);
      for (final r in _rows) {
        r.value.clear();
        r.promo = false;
      }
      await _load();
      if (mounted) {
        showToast(context,
            '${data.length} produk tersimpan.');
        if (widget.initialStoreId != null) Navigator.of(context).maybePop();
      }
    } catch (e) {
      setState(() => _error = 'Gagal menyimpan: ${friendlyError(e)}');
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final topic = _sales ? HelpTopic.sales : HelpTopic.pricing;
    return Scaffold(
      appBar: AppBar(
        title: Text(_sales ? 'Catat penjualan' : 'Catat harga'),
        actions: [HelpButton(topic)],
        bottom: HelpBar(topic),
      ),
      bottomNavigationBar: _loading || _stores.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_error!, style: TextStyle(color: cs.error)),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                      onPressed: _saving ? null : _save,
                      child: Text(_saving
                          ? 'Menyimpan...'
                          : _filled == 0
                              ? 'Simpan semua'
                              : 'Simpan semua ($_filled produk)'),
                    ),
                  ),
                ]),
              ),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _stores.isEmpty
              ? const Center(
                  child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Belum ada toko yang ditugaskan kepadamu. Hubungi manajer.'),
                ))
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        if (widget.initialStoreId == null)
                          DropdownButtonFormField<String>(
                            initialValue: _storeId,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Toko'),
                            items: [
                              for (final s in _stores)
                                DropdownMenuItem(
                                    value: s['id'] as String,
                                    child: Text('${s['name']}',
                                        overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: (v) => setState(() => _storeId = v),
                          )
                        else
                          Text(
                              '${_stores.firstWhere((s) => s['id'] == _storeId, orElse: () => {'name': ''})['name']}',
                              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        if (_sales)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              icon: const Icon(Icons.event),
                              label: Text('Tanggal: ${fmtDate(DateFormat('yyyy-MM-dd').format(_date))}'),
                              onPressed: _pickDate,
                            ),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          _sales
                              ? 'Isi jumlah terjual di samping setiap produk. Kosongkan produk yang tidak terjual.'
                              : 'Isi harga di rak di samping setiap produk. Nyalakan Promo jika harganya harga promo.',
                          style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        for (final r in _rows)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                                child: Row(children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(r.name,
                                            style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                        if (!_sales)
                                          Row(mainAxisSize: MainAxisSize.min, children: [
                                            Text('Promo', style: t.bodySmall),
                                            Transform.scale(
                                              scale: .8,
                                              child: Switch(
                                                value: r.promo,
                                                onChanged: (v) => setState(() => r.promo = v),
                                              ),
                                            ),
                                          ]),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  SizedBox(
                                    width: _sales ? 96 : 130,
                                    child: TextField(
                                      controller: r.value,
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.right,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: _sales ? '0' : 'Harga',
                                        prefixText: _sales ? null : 'Rp ',
                                        suffixText: _sales ? 'unit' : null,
                                      ),
                                    ),
                                  ),
                                ]),
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text('Produk tidak ada di daftar?', style: t.titleSmall),
                        const SizedBox(height: 8),
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: ProductField(controller: _extra, label: 'Nama produk')),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: OutlinedButton(onPressed: _addProduct, child: const Text('Tambah')),
                          ),
                        ]),
                        if (_recent.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Text('Terakhir kamu catat', style: t.titleSmall),
                          for (final r in _recent)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              title: Text('${r['product_name']}'),
                              subtitle: Text(
                                  '${(r['stores'] as Map?)?['name'] ?? ''}, ${fmtDate(_sales ? r['sale_date'] : r['created_at'])}'),
                              trailing: Text(_sales
                                  ? '${r['units_sold']} unit'
                                  : '${fmtRupiah(r['price_idr'])}${r['is_promo'] == true ? ' (promo)' : ''}'),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
    );
  }
}
