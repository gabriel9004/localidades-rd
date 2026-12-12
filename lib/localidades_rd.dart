import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'src/catalog.dart';

export 'src/catalog.dart' show Catalog, Locality, PlaceName, geoDomVersion;

/// Loads the package's pinned GeoDOM assets, without invoking a web API.
abstract final class CatalogoRD {
  static Future<Catalog> cargar({AssetBundle? bundle}) async {
    final source = bundle ?? rootBundle;
    final raw = await Future.wait([
      for (final key in ['provincias_alias', 'municipios_alias', 'dm_alias'])
        source.loadString('packages/localidades_rd/assets/geodom/$key.json'),
    ]);
    return Catalog.fromJsonSources(
      raw[0],
      raw[1],
      raw[2],
      sourceVersion: geoDomVersion,
    );
  }
}

/// An embeddable form field; the host owns persistence, styling, and validation.
class LocalidadRdField extends FormField<Locality> {
  LocalidadRdField({
    required Catalog catalog,
    String label = 'Localidad',
    super.key,
    super.initialValue,
    super.enabled,
    super.onSaved,
    super.validator,
    super.autovalidateMode,
  }) : super(
         builder: (field) => InputDecorator(
           decoration: InputDecoration(
             labelText: label,
             errorText: field.errorText,
             border: const OutlineInputBorder(),
             enabled: enabled,
           ),
           child: Align(
             alignment: Alignment.centerLeft,
             child: OutlinedButton.icon(
               icon: const Icon(Icons.place_outlined),
               label: Text(
                 field.value == null
                     ? 'Elegir localidad'
                     : '${field.value!.name} · ${field.value!.parents}',
               ),
               onPressed: !enabled
                   ? null
                   : () async {
                       final result = await Navigator.of(field.context)
                           .push<Locality>(
                             MaterialPageRoute(
                               builder: (_) => _SelectorPage(catalog: catalog),
                             ),
                           );
                       if (field.mounted && result != null)
                         field.didChange(result);
                     },
             ),
           ),
         ),
       );
}

class _SelectorPage extends StatefulWidget {
  const _SelectorPage({required this.catalog});
  final Catalog catalog;
  @override
  State<_SelectorPage> createState() => _SelectorPageState();
}

class _SelectorPageState extends State<_SelectorPage> {
  String query = '';
  String? provinceCode, municipalityCode;
  Locality? selected;

  void filter(VoidCallback change) => setState(() {
    change();
    selected = null;
  });

  Widget choice({
    required Key fieldKey,
    required String label,
    required String? value,
    required List<PlaceName> items,
    required ValueChanged<String?> onChanged,
    String? help,
  }) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        key: fieldKey,
        isExpanded: true,
        isDense: true,
        menuMaxHeight: 380,
        value: value,
        hint: Text(help ?? 'Todas'),
        items: [
          DropdownMenuItem<String>(value: '', child: Text(help ?? 'Todas')),
          for (final item in items)
            DropdownMenuItem(
              value: item.code,
              child: Text(item.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: items.isEmpty
            ? null
            : (next) => onChanged(next == '' ? null : next),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog;
    final theme = Theme.of(context);
    final municipalities = provinceCode == null
        ? <PlaceName>[]
        : catalog.municipalities
              .where((p) => p.provinceCode == provinceCode)
              .toList();
    final started = query.trim().isNotEmpty || provinceCode != null;
    final matches = started
        ? catalog.search(
            query,
            provinceCode: provinceCode,
            municipalityCode: municipalityCode,
          )
        : <Locality>[];
    final current = selected;
    return Scaffold(
      appBar: AppBar(title: const Text('Localidades RD')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
          child: Align(
            alignment: Alignment.center,
            heightFactor: 1,
            child: SizedBox(
              width: 580,
              child: FilledButton(
                key: const Key('confirm'),
                onPressed: current == null
                    ? null
                    : () => Navigator.of(context).pop(current),
                child: const Text('Confirmar localidad'),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              children: [
                Text(
                  'Encuentra la localidad correcta',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  'GeoDOM offline · ${catalog.municipalities.length} municipios · '
                  '${catalog.districts.length} distritos\nVersión del catálogo: ${(catalog.sourceVersion?.length ?? 0) > 7 ? catalog.sourceVersion!.substring(0, 7) : catalog.sourceVersion ?? 'sin indicar'}',
                ),
                const SizedBox(height: 20),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Buscar localidad',
                    hintText: 'Ej. El Limón, Verón o Punta Cana',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => filter(() => query = value),
                ),
                const SizedBox(height: 12),
                choice(
                  fieldKey: const Key('province'),
                  label: 'Provincia o Distrito Nacional',
                  value: provinceCode,
                  items: catalog.provinces,
                  onChanged: (value) => filter(() {
                    provinceCode = value;
                    municipalityCode = null;
                  }),
                ),
                if (provinceCode != null) ...[
                  const SizedBox(height: 10),
                  choice(
                    fieldKey: const Key('municipality'),
                    label: 'Municipio',
                    value: municipalityCode,
                    items: municipalities,
                    help: 'Cualquiera',
                    onChanged: (value) =>
                        filter(() => municipalityCode = value),
                  ),
                ],
                const SizedBox(height: 16),
                if (!started)
                  const Text(
                    'Busca por nombre o elige una provincia para empezar.',
                  )
                else if (matches.isEmpty)
                  const Text('No hay coincidencias con estos filtros.')
                else ...[
                  if (matches.length > 35)
                    Text(
                      '${matches.length} coincidencias. Escribe más o elige una provincia para acotar.',
                    ),
                  ...matches
                      .take(35)
                      .map(
                        (place) => Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: current?.code == place.code
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: ListTile(
                            leading: Icon(
                              current?.code == place.code
                                  ? Icons.check_circle
                                  : Icons.place_outlined,
                            ),
                            selected: current?.code == place.code,
                            title: Text(place.name),
                            subtitle: Text(place.parents),
                            trailing: Text(
                              place.isDistrict ? 'Distrito' : 'Municipio',
                            ),
                            onTap: () => setState(() => selected = place),
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
