# Localidades RD · ejemplo de integración con GeoDOM

Versión preliminar 0.1.0 de un selector Flutter independiente. Proporciona un campo de formulario
para elegir ubicaciones dominicanas, con búsqueda por alias y filtros.
Funciona sin API, ubicación, mapas o red en tiempo de ejecución.
La app anfitriona decide cómo validar, mostrar y guardar el resultado.

## Probar el ejemplo independiente

Con Flutter 3.50.1 o un SDK compatible con las dependencias del paquete:

```sh
cd example
flutter pub get
flutter test
flutter run -d chrome
```

Abre «Elegir localidad», escribe `el limon`, elige Jimaní y confirma.
«Guardar ejemplo» muestra los códigos de provincia (`10`), municipio
(`1001`) y distrito (`100102`) junto a la versión del catálogo.
Guardar sin elegir debe mostrar un error. «Limpiar formulario» borra la
selección. `Verón` y `Punta Cana` deben devolver el mismo distrito.

## Integrar en otra app

Copia la carpeta del paquete al lado de tu proyecto y añade esto dentro
de `dependencies` (ajusta la ruta relativa):

```yaml
localidades_rd:
  path: ../Localidades-RD-Aporte
```

Después de inicializar Flutter, carga el catálogo una vez:
`final catalog = await CatalogoRD.cargar();`. Dentro de un `Form`:

```dart
import 'package:localidades_rd/localidades_rd.dart';

// En el formulario:
LocalidadRdField(
  catalog: catalog,
  validator: (value) => value == null ? 'Elige una localidad.' : null,
  onSaved: (value) {
    if (value != null) {
      final selection = value.toJson(); // persiste donde corresponda
      // selection['districtCode'] es null si elegiste solo un municipio.
    }
  },
)
```

La app de ejemplo depende del paquete por ruta; no accede directamente a sus
archivos ni importa módulos internos. La app anfitriona no declara los assets
otra vez. El paquete declara sus propios JSON. También se puede construir un
`Catalog` con `Catalog.fromJsonSources` si se necesita inyectar otro
snapshot compatible. Pasa sourceVersion si usas tu propio catálogo; sin ese dato, la versión queda en null y no se atribuye a GeoDOM.

## Datos y alcance

Daniel E. de la Rosa / GeoDOM (Adatar), datos de la ONE. Los tres JSON
originales se mantienen sin modificar en `assets/geodom/` y sus metadatos
declaran licencia **CC0 1.0**. Versión fijada:
https://github.com/GeoDOMProject/geodom-data-contributions/tree/1dc2cf87044b7713fbd42c9cb3c6309aeda40eb4/datasets

32 divisiones de nivel provincial (incluye el Distrito Nacional), 158
municipios, 235 distritos municipales. Las entradas de cabecera no se
muestran como un distrito adicional. Los códigos se preservan como texto.
No es un registro oficial actualizado en tiempo real: no se incluyen calles,
ubicaciones exactas ni códigos postales. El proyecto no es oficial ni está afiliado a GeoDOM, Adatar, la ONE ni al Gobierno dominicano.

## Licencias

El código y la documentación original del repositorio se distribuyen bajo [MIT](LICENSE). Los archivos GeoDOM conservan [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) y su autoría original.

## Mejoras y reportes

Para informar un problema, indica la versión de Flutter, la plataforma, la búsqueda o filtro y el código esperado. Usa datos ficticios; no adjuntes direcciones privadas ni registros de clientes.
