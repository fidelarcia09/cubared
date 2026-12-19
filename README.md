# CubaRed Android

Aplicación móvil nativa para la comunidad cubana, construida con Flutter y conectada al proyecto Supabase existente **CubaRed**.

## Navegación
- **Inicio:** publicaciones de la comunidad.
- **Negocios:** escaparates independientes con planes Básico y Premium; los productos se muestran dentro de su negocio.
- **Chats:** conversaciones privadas en tiempo real con interfaz propia.
- **Revolico:** catálogo común de productos; las cuentas personales tienen un límite de 3 publicaciones.
- **Cuenta:** datos personales, seguridad, cerrar sesión y, solo para el rol Supabase `admin`, administración de usuarios.

## Supabase
- Reutiliza el proyecto existente `auocjrjxauoeyrbrmxhy` y Supabase Auth.
- Mantiene el rol original `app_metadata.role = admin`.
- Las cuentas nuevas quedan pendientes hasta que el administrador apruebe su acceso.
- La función `cubared-admin-users` lista usuarios, aprueba/rechaza solicitudes y suspende/reactiva cuentas.
- RLS está activado en las tablas sociales `cr_*`.
- La zona Admin solo contiene gestión de usuarios: no incluye planes, pagos ni avisos push.
- Las tablas heredadas de tiendas, planes y notificaciones no se borran ni se modifican.

## Compilación
GitHub Actions genera el APK Android desde `.github/workflows/build-apk.yml`.

## Pendiente antes de producción
La app ya usa autenticación y datos reales para las secciones principales. Todavía deben terminarse la subida directa de fotos, el cobro mensual de los planes, la verificación documental de elegibilidad cubana, las pruebas de seguridad completas y las pruebas en dispositivos Android reales. El límite de tres productos también se valida en la base de datos.
