# h5p_flutter

Flutter plugin (work in progress) to render existing H5P packages inside mobile and web apps.

## Objetivo

- Load `.h5p` bundles exported from the official H5P platform.
- Focus exclusively on playback; authoring new H5P content is out of scope.
- Reuse the original JavaScript for web while injecting responsive tweaks for mobile.

## Repositorios de referencia

- [h5p/h5p-components](https://github.com/h5p/h5p-components)
- [h5p/h5p-interactive-video](https://github.com/h5p/h5p-interactive-video)

Estos repositorios contienen los scripts y estilos oficiales que se deben empaquetar en la aplicación y servir desde un `WebView` o desde la web.

## Arquitectura propuesta

- **Dart layer**: exposes widgets and controllers to unpack and serve H5P assets.
- **Native layer (Android/iOS)**: hosts a `WebView` plus a JavaScript ↔ Flutter bridge to forward events (progress, scores, errors).
- **Web layer**: reuses the original H5P assets, letting the browser drive the experience.
- **Mobile adapter**: injects CSS/JS helpers for viewport management, gestures, and responsive layout fixes.

## Flujo general

1. El usuario selecciona o descarga un paquete `.h5p`.
2. El plugin descomprime el paquete y registra los assets (HTML, JS, CSS, librerías) en una carpeta temporal accesible para el `WebView`.
3. Se inicializa el `WebView` con un HTML bootstrap que carga `h5p-standalone` y las librerías del paquete.
4. En móvil se aplican parches de estilo (viewport meta, tamaños responsivos, ocultar elementos no móviles). En web se sirve el HTML original.
5. Se exponen eventos (por ejemplo, `onContentLoaded`, `onUserStatement`, `onScoreChanged`) a través del canal de plataforma.

## Próximos pasos de implementación

1. Añadir plataformas con `flutter create -t plugin --platforms android,ios,web .`.
2. Diseñar una API pública (por ejemplo, `H5PView`, `H5PController`).
3. Integrar un descompresor ZIP nativo/Dart para manejar paquetes `.h5p`.
4. Implementar la capa de WebView en Android (`WebView` + canal de mensajes) e iOS (`WKWebView`).
5. Crear el bootstrap HTML que inyecta los assets de los repositorios de referencia.
6. Definir adaptaciones móviles (CSS/JS) para asegurar la responsividad.
7. Publicar ejemplos funcionales en `example/` demostrando tanto carga local como remota.

## Uso esperado (borrador)

```dart
final controller = H5PController(
	package: H5PPackage.fromAsset('assets/h5p/interactive-video.h5p'),
);

H5PView(
	controller: controller,
	onCompleted: (score) => debugPrint('Score: $score'),
);
```

> Nota: La API anterior es referencial; se consolidará cuando el núcleo del plugin esté implementado.

## Documentación adicional

- Consulta `docs/implementacion.md` para una guía detallada de integración y personalización.
- Revisa el directorio `example/` (por completar) para un ejemplo mínimo ejecutable.

## Contribuir

Se agradecen issues y PRs con mejoras en compatibilidad, ejemplos y documentación. Antes de contribuir, sincroniza los repositorios de H5P listados arriba y respeta sus licencias.
