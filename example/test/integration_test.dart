import 'package:flutter_test/flutter_test.dart';
import 'package:localidades_rd/localidades_rd.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ejemplo_localidades_rd/main.dart';

void main() {
  testWidgets(
    'app consumidora carga los assets del paquete y recibe su selección',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final catalog = (await tester.runAsync(CatalogoRD.cargar))!;
      expect(catalog.districts, hasLength(235));
      await tester.pumpWidget(EjemploEntrega(catalog: catalog));
      await tester.tap(find.text('Guardar ejemplo'));
      await tester.pumpAndSettle();
      expect(find.text('Elige una localidad.'), findsOneWidget);

      await tester.tap(find.text('Elegir localidad'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'el limon');
      await tester.pumpAndSettle();
      expect(find.text('El Limón'), findsNWidgets(3));
      await tester.tap(find.text('Jimaní · Independencia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar localidad'));
      await tester.pumpAndSettle();
      expect(find.text('El Limón · Jimaní · Independencia'), findsOneWidget);
      await tester.tap(find.text('Guardar ejemplo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('"provinceCode": "10"'), findsOneWidget);
      expect(find.textContaining('"municipalityCode": "1001"'), findsOneWidget);
      expect(find.textContaining('"districtCode": "100102"'), findsOneWidget);
      expect(find.textContaining(geoDomVersion), findsOneWidget);
      await tester.tap(find.text('Limpiar formulario'));
      await tester.pumpAndSettle();
      expect(find.text('Elegir localidad'), findsOneWidget);
      expect(find.textContaining('"districtCode": "100102"'), findsNothing);
    },
  );
}
