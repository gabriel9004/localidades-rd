import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:localidades_rd/localidades_rd.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    runApp(EjemploEntrega(catalog: await CatalogoRD.cargar()));
  } catch (error) {
    debugPrint('Error al cargar el catálogo: $error');
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('No se pudo abrir el catálogo incluido.')),
        ),
      ),
    );
  }
}

class EjemploEntrega extends StatelessWidget {
  const EjemploEntrega({required this.catalog, super.key});
  final Catalog catalog;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Ejemplo de entrega',
    theme: ThemeData(colorSchemeSeed: const Color(0xff245d53)),
    home: _Formulario(catalog: catalog),
  );
}

class _Formulario extends StatefulWidget {
  const _Formulario({required this.catalog});
  final Catalog catalog;
  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  final form = GlobalKey<FormState>();
  Locality? saved;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Formulario de entrega')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('App de ejemplo · GeoDOM offline'),
              const SizedBox(height: 18),
              LocalidadRdField(
                catalog: widget.catalog,
                validator: (value) =>
                    value == null ? 'Elige una localidad.' : null,
                onSaved: (value) => setState(() => saved = value),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  final state = form.currentState!;
                  if (state.validate()) state.save();
                },
                child: const Text('Guardar ejemplo'),
              ),
              TextButton(
                onPressed: () {
                  form.currentState!.reset();
                  setState(() => saved = null);
                },
                child: const Text('Limpiar formulario'),
              ),
              if (saved != null)
                SelectableText(
                  const JsonEncoder.withIndent('  ').convert(saved!.toJson()),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
