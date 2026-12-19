# CubaRed Android

Aplicación Flutter nativa para la comunidad cubana. Este commit sustituye la antigua web y los prototipos anteriores de este repositorio. El historial de Git se conserva.

## Navegación
- Inicio: publicaciones de la comunidad.
- Negocios: escaparates con planes mensuales Básico y Premium.
- Chats: mensajería con interfaz propia.
- Revolico: catálogo general; máximo 3 productos por cuenta personal.
- Cuenta: datos personales, seguridad y cierre de sesión.

## Stack
- Flutter / Dart
- Supabase Auth, Postgres, Storage y Realtime (integración real pendiente)
- GitHub Actions para compilar el APK Android.

## Estado
La primera entrega es una base visual navegable con datos de demostración. Autenticación, publicaciones persistentes, imágenes, mensajería en tiempo real, negocios, verificación de ciudadanía, pagos y suscripciones todavía necesitan integración con Supabase. Los planes no cobran dinero en esta versión.

No incluyas claves service_role en una aplicación móvil. Para Supabase usa la URL del proyecto y la clave anon/publishable con RLS activado.
