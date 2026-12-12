# CubaRed Android (Flutter)

Aplicación Android nativa en preparación. Se conecta al mismo proyecto Supabase que utiliza la web; no crea una base de datos independiente ni duplica usuarios.

## Primera base implementada

- Flutter y Dart dentro de `android-app/`.
- Supabase Flutter inicializado con el mismo Project URL y publishable key pública de la web.
- Navegación inferior: Inicio, Tiendas, Panel y Mi cuenta.
- Inicio de sesión y registro por correo con Supabase Auth.
- Directorio que consulta las tiendas publicadas de `public.stores`.
- Panel inicial que consulta la tienda del usuario autenticado.
- Identidad visual CubaRed: azul `#123B70`, rojo `#D62839`, fondo `#F5F7FA`, tipografía y tarjetas limpias.

## Estado

Esta es la base inicial, no una versión completa ni un APK listo para publicar. Las funciones de catálogo y detalle, edición de portada, gestión de productos, reseñas, planes, solicitudes y chat de soporte, administración y Asistente CubaRed se migrarán por etapas y se probarán contra los datos existentes.

No se modificó el esquema de Supabase para crear tablas paralelas.

## Requisitos

- Flutter estable con Dart 3.5 o superior.
- Android Studio o VS Code con Flutter SDK.

## Preparar el proyecto Android y ejecutar

Desde esta carpeta, en un equipo con Flutter instalado:

```bash
flutter create . --platforms android --org com.cubared --project-name cubared
flutter pub get
flutter analyze
flutter test
flutter run
```

El comando `flutter create` genera los archivos nativos Android y Gradle que dependen de la versión local del SDK.

## Backend compartido

- Supabase Project ID: `auocjrjxauoeyrbrmxhy`
- URL: `https://auocjrjxauoeyrbrmxhy.supabase.co`
- Se utiliza exclusivamente la publishable key pública de cliente.

Nunca incluir una clave `service_role`, secret key ni credenciales privadas en la app.

## Próximas etapas

1. Completar recuperación de contraseña y retorno de autenticación por deep link.
2. Igualar directorio, ficha de tienda, filtros, productos y carrito/WhatsApp.
3. Migrar Panel: portada, productos, límite por plan y personalización.
4. Migrar reseñas, planes, solicitudes y conversaciones de soporte.
5. Integrar roles y panel de administración con los permisos actuales.
6. Conectar el Asistente CubaRed a la función existente, respetando la sesión.
7. Ejecutar pruebas en Android y generar APK de prueba cuando los flujos estén validados.
