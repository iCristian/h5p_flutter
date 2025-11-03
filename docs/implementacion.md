# Implementacion del plugin H5P para Flutter

Este documento describe el plan de trabajo para construir el plugin `h5p_flutter` cuya responsabilidad es renderizar paquetes H5P ya existentes en Flutter.

## 1. Alcance

- Reproduccion de contenido `.h5p` en Android, iOS y Web.
- Adaptaciones de estilo para experiencia movil.
- Sin soporte para crear o editar paquetes H5P desde la app.

## 2. Conceptos clave de H5P

1. Un paquete `.h5p` es un archivo ZIP que contiene:
   - `content/` con `content.json` y assets propios del modulo.
   - `libraries/` con las librerias compartidas (JS, CSS, dependencias).
   - `h5p.json` con metadatos generales (titulo, version, etc.).
2. Las librerias de los repositorios [h5p-components](https://github.com/h5p/h5p-components) y [h5p-interactive-video](https://github.com/h5p/h5p-interactive-video) se deben empaquetar como recursos estaticos para que el runtime se comporte igual que en la web.

## 3. Arquitectura proactiva

| Capa | Responsabilidad |
| --- | --- |
| Dart | API publica (`H5PView`, `H5PController`, `H5PPackage`), gestion de estados, acceso al sistema de archivos. |
| Android/iOS | `WebView` embebido, canal de mensajes nativo, manejo de permisos y descargas. |
| Web | Implementacion basada en `HtmlElementView` que inyecta los assets originales de H5P. |
| Bootstrap HTML | Plantilla que importa `h5p-standalone.js`, estilos y carga el contenido del paquete. |

## 4. Flujo de carga

1. **Entrada:** ruta local, almacenamiento en memoria o descarga remota de un archivo `.h5p`.
2. **Descompresion:** usar `archive` (Dart) para extraer en una carpeta temporal.
3. **Registro de assets:** copiar librerias globales (H5P core) y del paquete a una ubicacion accesible.
4. **Bootstrap:** generar un HTML (plantilla) que haga `H5PIntegration = {...}` y llame a `H5P.init()`.
5. **Render:** cargar el HTML en el `WebView` nativo (o en la vista web) e inicializar listeners.
6. **Eventos:** despachar eventos (completado, declaraciones xAPI, errores) a Dart mediante `postMessage`.

## 5. Adaptaciones mobiles

- Inyectar meta `viewport` y estilos responsivos (ej. `html, body { height: 100%; }`).
- Ajustar elementos de UI que en web dependen de hover (botones, tooltips).
- Forzar tamaños maximos a 100% del ancho/alto del contenedor.
- Opcional: permitir fullscreen controlado por Flutter para videos interactivos.

## 6. API propuesta (borrador)

```dart
class H5PController {
  H5PController({required H5PPackage package});

  Future<void> initialize();
  Future<void> dispose();
  Stream<H5PEvent> get events;
}

class H5PPackage {
  const H5PPackage.fromAsset(String assetPath);
  const H5PPackage.fromFile(File file);
  const H5PPackage.fromBytes(Uint8List bytes);
}

class H5PView extends StatelessWidget {
  const H5PView({super.key, required this.controller});

  final H5PController controller;
  final Widget? placeholder;
  final ValueChanged<H5PScoreEvent>? onScore;
  final ValueChanged<H5PStateEvent>? onStateChanged;

  @override
  Widget build(BuildContext context) {
    // Implementacion pendiente
  }
}
```

> Nota: la API es referencial; los nombres finales pueden cambiar durante el desarrollo.

## 7. Integracion con los repositorios H5P

1. Clonar los repositorios de referencia como submodulos o descargar un release estable.
2. Seleccionar las librerias necesarias para los tipos de contenido que se desean soportar.
3. Empaquetar los archivos JS/CSS en el directorio `assets/h5p/core/` y declararlos en `pubspec.yaml`.
4. Para web, exponer los assets via `AssetBundle` y servirlos desde `web/`.
5. Para movil, copiarlos al sandbox del dispositivo y referenciarlos con URLs locales (por ejemplo `asset://` Android, `WKURLSchemeHandler` iOS).

## 8. Ejemplo de uso (planificado)

```dart
final controller = H5PController(
  package: H5PPackage.fromAsset('assets/h5p/interactive-video.h5p'),
);

class H5PDemoScreen extends StatefulWidget {
  const H5PDemoScreen({super.key});

  @override
  State<H5PDemoScreen> createState() => _H5PDemoScreenState();
}

class _H5PDemoScreenState extends State<H5PDemoScreen> {
  late final H5PController _controller = controller;

  @override
  void initState() {
    super.initState();
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('H5P demo')),
      body: H5PView(
        controller: _controller,
        onScore: (event) => debugPrint('Score: ${event.score}/${event.maxScore}'),
      ),
    );
  }
}
```

## 9. Guion para la carpeta `example/`

- Pantalla que muestra como seleccionar un archivo `.h5p` desde el sistema de archivos.
- Escenario con un paquete incluido en assets para pruebas offline.
- Botones para inspeccionar eventos (`xAPI`, progreso, errores) desde la consola.

## 10. Pruebas y QA

- Tests de unidad para la logica de descompresion y lectura de `content.json`.
- Golden tests (web) para verificar que el HTML generado contenga las rutas esperadas.
- Tests de integracion en `integration_test/` para asegurar que el `WebView` carga el contenido.

## 11. Roadmap sugerido

1. Inicializar soporte de plataformas (Android, iOS, Web).
2. Construir el `bootstrap` HTML reutilizable.
3. Integrar canal de comunicacion bidireccional con JavaScript.
4. Exponer API publica estable y documentada.
5. Preparar guia de publicacion y ejemplo completo.

## 12. Recursos adicionales

- Documentacion oficial: https://h5p.org/documentation
- H5P Standalone demo: https://github.com/tunapanda/h5p-standalone
- Guia de Flutter WebView: https://docs.flutter.dev/cookbook/plugins/play-video
