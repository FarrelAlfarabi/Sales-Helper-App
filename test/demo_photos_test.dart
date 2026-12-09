import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zonein/core/demo/demo_data.dart';
import 'package:zonein/core/demo/demo_http_client.dart';

void main() {
  test('setiap foto contoh di data demo ada di web/demo', () {
    final db = DemoData();
    final paths = <String>[
      for (final v in db.t('store_visits')) '${v['store_photo_url']}',
      for (final v in db.t('product_placements')) '${v['photo_url']}',
      for (final v in db.t('shelf_checks')) '${v['photo_path']}',
      for (final v in db.t('execution_photos')) '${v['photo_path']}',
      for (final v in db.t('attendance_records')) '${v['clock_in_selfie_url']}',
    ];
    for (final p in paths) {
      final url = demoPhotoUrl(p);
      final file = File('web/demo/${url.split('/').last}');
      expect(file.existsSync(), isTrue, reason: '$p -> $url');
    }
  });

  test('analisis Cek Rak contoh cocok dengan fotonya', () {
    final db = DemoData();
    for (final c in db.t('shelf_checks')) {
      final a = c['analysis'] as Map;
      expect(c['summary'], a['summary']);
      expect((a['competitors'] as List), isNotEmpty);
    }
    expect(db.t('price_reports').any((r) => '${r['product_name']}'.contains('pesaing')), isTrue);
  });
}
