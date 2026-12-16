# CubaRed Automatización — Android

Aplicación Flutter/Android privada para capturar únicamente transferencias PAGOxMOVIL notificadas por Google Messages.

## Segundo plano
- Un `NotificationListenerService` recibe las notificaciones aunque la pantalla de CubaRed Automatización esté cerrada, siempre que el usuario haya concedido el acceso a notificaciones y Android mantenga el servicio activo.
- Cada transferencia válida se guarda primero en SQLite local y dispara un trabajo inmediato de Android WorkManager.
- WorkManager también programa un trabajo periódico cada 15 minutos y reintentos exponenciales con red disponible.
- La cola se procesa en lotes de 50 y se vacía en varias tandas por ejecución.
- Los datos locales solo se borran tras una respuesta del servidor que confirma recepción, duplicado o un estado terminal de revisión.\n- Si una fila devuelve RETRY, se marca con intento y hora local para moverla al final de la cola; un evento problemático no bloquea los siguientes.
- El refresh token y access token se guardan con Android EncryptedSharedPreferences. Al cerrar sesión se borran.
- WorkManager persiste sus trabajos y los reprograma después de reiniciar el dispositivo.

## Límites de Android
- Android puede retrasar trabajos periódicos por ahorro de batería o falta de red.
- Si el usuario fuerza la detención de la aplicación desde Ajustes, Android detiene los servicios y trabajos hasta que la abra de nuevo.
- Las notificaciones agrupadas o recortadas que no contienen el texto completo se ignoran, para evitar registrar datos incompletos.
- Debe mantenerse habilitado el acceso a notificaciones para CubaRed Automatización.

## Construir
Requisitos: Flutter stable, Android SDK y Java 17.

```bash
flutter pub get
flutter analyze
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://auocjrjxauoeyrbrmxhy.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=TU_CLAVE_PUBLICABLE
```

El workflow de GitHub Actions genera el APK release y lo publica como artefacto de la ejecución.

## Seguridad
- Nunca añadir una clave `service_role` al APK.
- El número de cuenta receptora se configura únicamente como secreto de la Edge Function `CUBARED_CUP_RECEIVER_ACCOUNT`.
- El acceso al endpoint exige una sesión de administrador válida.
