import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:wird_app/features/adhkar/data/models/dhikr_model.dart';

void main() {
  test('Check all 70 items can be parsed by DhikrItem.fromJson', () {
    final file = File('assets/data/adhkar.json');
    final jsonStr = file.readAsStringSync();
    final data = json.decode(jsonStr) as Map<String, dynamic>;
    final adhkar = data['adhkar'] as List;

    int successCount = 0;
    for (var i = 0; i < adhkar.length; i++) {
      try {
        final item = DhikrItem.fromJson(adhkar[i] as Map<String, dynamic>);
        expect(item.id.isNotEmpty, isTrue);
        expect(item.text.isNotEmpty, isTrue);
        expect(item.count > 0, isTrue);
        successCount++;
      } catch (e, stack) {
        fail('Item at index $i failed: $e\nData: ${adhkar[i]}\nStack: $stack');
      }
    }
    // ignore: avoid_print
    print('Successfully parsed $successCount / ${adhkar.length} items');
  });
}
