# CubaRed Android · Flutter

App Android nativa de CubaRed en desarrollo activo. La app usa el mismo proyecto Supabase que la web: mismas cuentas, tiendas, productos, reseñas, planes y solicitudes. No crea una base de datos paralela.

## Funciones implementadas en esta base

- Navegación inferior: Inicio, Tiendas, Panel y Mi cuenta.
- Identidad visual CubaRed: azul `#123B70`, rojo `#D62839`, fondo `#F5F7FA`, tarjetas y espaciado limpio.
- Supabase Auth: registro, inicio y solicitud de recuperación de contraseña.
- Directorio público de tiendas, búsqueda por texto y filtro por provincia.
- Ficha de tienda con portada, catálogo, opiniones y contacto por WhatsApp.
- Carrito de compra y envío del pedido preparado por WhatsApp, sin crear órdenes paralelas.
- Edición de productos, precios, descripciones y fotografías desde el panel.
- Reseñas públicas de tiendas, usando las políticas existentes.
- Panel de propietario: crear tienda, editar datos, cambiar portada, añadir y eliminar productos.
- Límite de productos consultado desde la suscripción real del usuario.
- Planes Básico, Pro, Ultra y Socio, cotización por duración y descuentos, datos de transferencia y chat de seguimiento.
- Panel administrativo protegido por `app_metadata.role = admin`, con solicitudes, chat, aprobación y consulta de usuarios.
- Referencias públicas de CubaRed con el límite semanal aplicado por el backend.
- Asistente de CubaRed conectado a la Edge Function existente.
- Pruebas Flutter y compilación automática de APK de depuración.

## Backend y seguridad

- Supabase Project ID: `auocjrjxauoeyrbrmxhy`
- URL: `https://auocjrjxauoeyrbrmxhy.supabase.co`
- La app utiliza únicamente la publishable key pública.
- Los permisos dependen de las políticas RLS existentes. No se añade una clave `service_role` al cliente.
- Las imágenes usan el bucket actual `cubared-store-media`.
- Los chats consultan las tablas existentes; no se crean tablas paralelas.

## Ejecutar en un equipo con Flutter

Desde esta carpeta:

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
```

El directorio nativo `android/` y `pubspec.lock` se generan y se guardan en el repositorio mediante el flujo de integración continua.

## APK de prueba

Cada ejecución correcta del flujo **Flutter Android checks** publica un artefacto llamado `cubared-android-debug` durante 14 días. En GitHub abre Actions → Flutter Android checks → la ejecución más reciente → Artifacts.

Este APK es de depuración y no está firmado para publicación en Google Play.

## Pendiente antes de una versión de producción

- Configurar y validar enlaces profundos para recuperación de contraseña y retorno de autenticación.
- Completar pruebas funcionales en un dispositivo Android real.
- Preparar firma de release y generar APK/AAB de producción. Para ello hacen falta las credenciales de firma del propietario.
