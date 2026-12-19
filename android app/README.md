# CubaRed — aplicación oficial Android y iPhone

Aplicación Flutter multiplataforma que presenta la web oficial de CubaRed dentro de una ventana nativa de aplicación.

## Cómo mantiene la misma web

- Carga la web oficial publicada en GitHub Pages: `https://fidelarcia09.github.io/cubared/`.
- Reutiliza su diseño adaptable, proporciones, navegación, catálogo, tiendas, ShopCR, cuenta y panel.
- Comparte el mismo backend Supabase a través de la web; no crea tablas ni modifica datos, políticas o funciones.
- Los enlaces externos (por ejemplo, WhatsApp, teléfono y correo) se abren con la aplicación correspondiente.
- Los formularios de selección de archivos se gestionan con el selector del sistema mediante InAppWebView.
- Incluye indicador de carga, pantalla de reconexión y botón Atrás del sistema.

## Plataformas

- Android: el workflow compila un APK de prueba instalable.
- iOS: el workflow genera el proyecto Xcode, compila sin firma y publica el artefacto `.app` para validar la compilación. Para instalarlo en un iPhone o distribuirlo por App Store se necesita firma y aprovisionamiento de Apple.

El proyecto iOS se genera en CI a partir de Flutter para mantener el repositorio ligero; puede regenerarse desde la carpeta `android app/` con Flutter usando `flutter create --platforms=ios --org com.cubared --project-name cubared_official .`.

## Limitaciones que requieren integración nativa adicional

Las notificaciones push del sistema no se heredan automáticamente de una página web dentro de WebView. El centro de novedades dentro de CubaRed sigue siendo el de la web; la entrega push nativa para Android/iOS requiere configurar FCM/APNs y sus credenciales por separado.

## Compilación

El workflow `.github/workflows/cubared-official-apk.yml` analiza el código y compila Android y iOS. El APK de Android usa firma de depuración para pruebas internas; no es una firma de publicación de Play Store.


La app móvil no incorpora claves privilegiadas: la web mantiene su configuración pública actual y las reglas de acceso siguen aplicándose desde Supabase.


La vista integrada utiliza el plugin oficial `webview_flutter` para evitar dependencias Android WebView de terceros incompatibles con el toolchain actual.
