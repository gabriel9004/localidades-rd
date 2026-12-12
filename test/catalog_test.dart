import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:localidades_rd/localidades_rd.dart';

void main() {
  final Catalog catalog = Catalog.fromJsonSources(
    File('assets/geodom/provincias_alias.json').readAsStringSync(),
    File('assets/geodom/municipios_alias.json').readAsStringSync(),
    File('assets/geodom/dm_alias.json').readAsStringSync(),
  );

  test('pinned GeoDOM snapshot keeps levels and parent codes distinct', () {
    expect(catalog.provinces, hasLength(32));
    expect(catalog.municipalities, hasLength(158));
    expect(catalog.districts, hasLength(235));
    expect(catalog.seats, hasLength(158));
    expect(
      catalog.provinces.firstWhere((p) => p.code == '01').name,
      'Distrito Nacional',
    );
    expect(
      catalog.municipalities.any(
        (m) => m.code == '0101' && m.provinceCode == '01',
      ),
      isTrue,
    );
    expect(catalog.districts.any((d) => d.code.endsWith('01')), isFalse);
  });

  test('homonyms keep their three separately selectable codes', () {
    expect(
      catalog.search('  EL   LIMON  ').map((p) => p.code),
      unorderedEquals(['250703', '200102', '100102']),
    );
    expect(
      catalog
          .search('el limon', provinceCode: '10', municipalityCode: '1001')
          .single
          .code,
      '100102',
    );
  });

  test(
    'Verón and Punta Cana resolve to the same district code, without duplicates',
    () {
      for (final query in ['punta cana', 'Verón']) {
        final hits = catalog.search(query).where((p) => p.isDistrict).toList();
        expect(hits.map((p) => p.code), ['110104']);
      }
    },
  );

  test('a single municipality choice does not silently use a seat code', () {
    final matches = catalog.search(
      '',
      provinceCode: '01',
      municipalityCode: '0101',
    );
    final dn = matches.firstWhere((p) => !p.isDistrict);
    expect(dn.code, '0101');
    expect(dn.toJson()['districtCode'], isNull);
    expect(catalog.search('000000'), isEmpty);
  });
}
