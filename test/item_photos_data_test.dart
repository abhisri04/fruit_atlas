import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every bundled item photo exists, has a credit and a real item', () {
    final photos = jsonDecode(
      File('assets/data/item_photos.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final ids = <String>{
      for (final f in ['birds', 'heritage_sites'])
        for (final item
            in (jsonDecode(
                  File('assets/data/$f.json').readAsStringSync(),
                )['items']
                as List))
          item['id'] as String,
    };
    expect(photos, isNotEmpty);
    for (final MapEntry(:key, :value) in photos.entries) {
      expect(ids, contains(key));
      expect(File(value['image'] as String).existsSync(), isTrue, reason: key);
      expect((value['credit'] as String).trim(), isNotEmpty, reason: key);
    }
  });
}
