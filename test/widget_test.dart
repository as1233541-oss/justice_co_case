import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow_shop/models/product.dart';
import 'package:taskflow_shop/utils/responsive.dart';

void main() {
  group('columnsForWidth', () {
    test('phone widths give 2 columns', () {
      expect(columnsForWidth(360), 2);
      expect(columnsForWidth(599), 2);
    });

    test('tablet portrait widths give 4 columns', () {
      expect(columnsForWidth(600), 4);
      expect(columnsForWidth(899), 4);
    });

    test('wide tablet widths give 5 columns', () {
      expect(columnsForWidth(900), 5);
      expect(columnsForWidth(1280), 5);
    });
  });

  group('generated sample data', () {
    // Tests run from the project root, so this path is relative to it.
    final raw = File('assets/data/products.json').readAsStringSync();
    final products = (json.decode(raw) as List<dynamic>)
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();

    test('has between 40 and 60 products', () {
      expect(products.length, inInclusiveRange(40, 60));
    });

    test('every product has valid fields', () {
      for (final p in products) {
        expect(p.name, isNotEmpty);
        expect(p.category, isNotEmpty);
        expect(p.price, greaterThan(0));
        expect(p.stock, greaterThanOrEqualTo(0));
        expect(p.imageUrl, startsWith('https://picsum.photos/'));
      }
    });

    test('ids are unique', () {
      expect(products.map((p) => p.id!).toSet().length, products.length);
    });
  });
}
