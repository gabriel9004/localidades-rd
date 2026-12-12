import 'dart:convert';

const geoDomVersion = '1dc2cf87044b7713fbd42c9cb3c6309aeda40eb4';

class PlaceName {
  PlaceName(this.code, this.aliases);
  final String code;
  final List<String> aliases;
  String get name => aliases.first;
  String get provinceCode => code.substring(0, 2);
}

class Locality {
  Locality(
    this.province,
    this.municipality, {
    this.district,
    this.sourceVersion,
  });
  final PlaceName province, municipality;
  final PlaceName? district;
  final String? sourceVersion;
  bool get isDistrict => district != null;
  String get code => (district ?? municipality).code;
  String get name => (district ?? municipality).name;
  String get parents =>
      isDistrict ? '${municipality.name} · ${province.name}' : province.name;

  Map<String, Object?> toJson() => {
    'provinceCode': province.code,
    'municipalityCode': municipality.code,
    'districtCode': district?.code,
    'sourceVersion': sourceVersion,
  };

  late final String searchText = normalize(
    [
      code,
      ...province.aliases,
      ...municipality.aliases,
      ...?district?.aliases,
    ].join(' '),
  );
}

class Catalog {
  Catalog._(
    this.provinces,
    this.municipalities,
    this.districts,
    this.seats,
    this.sourceVersion,
  ) {
    final provinceByCode = {for (final p in provinces) p.code: p};
    final municipalityByCode = {for (final m in municipalities) m.code: m};
    PlaceName validProvince(PlaceName p) =>
        provinceByCode[p.provinceCode] ??
        (throw FormatException('Provincia sin vínculo: ${p.code}'));
    PlaceName validMunicipality(PlaceName p) =>
        municipalityByCode[p.code.substring(0, 4)] ??
        (throw FormatException('Municipio sin vínculo: ${p.code}'));
    for (final s in seats) {
      validMunicipality(s);
    }
    _options =
        [
          for (final m in municipalities)
            Locality(validProvince(m), m, sourceVersion: sourceVersion),
          for (final d in districts)
            Locality(
              validProvince(d),
              validMunicipality(d),
              district: d,
              sourceVersion: sourceVersion,
            ),
        ]..sort((a, b) {
          final nameOrder = normalize(a.name).compareTo(normalize(b.name));
          return nameOrder != 0 ? nameOrder : a.code.compareTo(b.code);
        });
  }
  final List<PlaceName> provinces, municipalities, districts, seats;
  final String? sourceVersion;
  late final List<Locality> _options;

  factory Catalog.fromJsonSources(
    String provinces,
    String municipalities,
    String districts, {
    String? sourceVersion,
  }) {
    final sixDigit = _parse(districts, 'DM', 6);
    return Catalog._(
      _parse(provinces, 'PROV', 2),
      _parse(municipalities, 'MUN', 4),
      sixDigit.where((d) => !d.code.endsWith('01')).toList(growable: false),
      sixDigit.where((d) => d.code.endsWith('01')).toList(growable: false),
      sourceVersion,
    );
  }

  static List<PlaceName> _parse(String payload, String prefix, int width) {
    final grouped = <String, Set<String>>{};
    final rows = (jsonDecode(payload) as Map<String, dynamic>)['data'] as List;
    for (final raw in rows) {
      final row = raw as Map<String, dynamic>;
      final code = row['${prefix}_ID'] as String;
      final label = (row['${prefix}_NAME'] as String).trim();
      if (label.isEmpty || label == '_NA_' || RegExp(r'^0+$').hasMatch(code))
        continue;
      if (code.length != width || !RegExp(r'^\d+$').hasMatch(code)) {
        throw FormatException('Código fuera de formato: $code');
      }
      (grouped[code] ??= {}).add(label);
    }
    return [
      for (final e in grouped.entries)
        PlaceName(e.key, List.unmodifiable(e.value)),
    ]..sort((a, b) => normalize(a.name).compareTo(normalize(b.name)));
  }

  List<Locality> search(
    String query, {
    String? provinceCode,
    String? municipalityCode,
  }) {
    final normalized = normalize(query);
    final words = normalized.isEmpty ? const <String>[] : normalized.split(' ');
    final candidates = _options
        .where((p) {
          if (provinceCode != null && p.province.code != provinceCode)
            return false;
          if (municipalityCode != null &&
              p.municipality.code != municipalityCode)
            return false;
          if (words.isEmpty && municipalityCode == null && p.isDistrict)
            return false;
          return true;
        })
        .toList(growable: false);
    if (words.isEmpty) return candidates;
    final exact = candidates
        .where(
          (p) =>
              p.code == normalized ||
              (p.district ?? p.municipality).aliases.any(
                (alias) => normalize(alias) == normalized,
              ),
        )
        .toList(growable: false);
    if (exact.isNotEmpty) return exact;
    return candidates
        .where((p) {
          final index = p.searchText.split(' ');
          return words.every(
            (word) => index.any((token) => token.startsWith(word)),
          );
        })
        .toList(growable: false);
  }
}

String normalize(String input) => input
    .toLowerCase()
    .replaceAll(RegExp('[áàä]'), 'a')
    .replaceAll(RegExp('[éèë]'), 'e')
    .replaceAll(RegExp('[íìï]'), 'i')
    .replaceAll(RegExp('[óòö]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u')
    .replaceAll(RegExp(r'[\u0300-\u0301\u0308]'), '')
    .replaceAll(RegExp(r'[^a-zñ0-9]+'), ' ')
    .trim();
