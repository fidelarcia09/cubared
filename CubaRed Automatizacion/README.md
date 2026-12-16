# CubaRed Automatizacion

Aplicación Android independiente para capturar y conciliar notificaciones de transferencias destinadas a CubaRed.

## Alcance
- Proyecto nuevo de CubaRed; no reutiliza ni copia la aplicación Gamevora.
- Gamevora se consultó únicamente como referencia técnica para identificar el paquete de origen y el formato del aviso bancario.
- Aplicación principal existente permanece separada.
- Backend conectado exclusivamente al proyecto Supabase CubaRed: `auocjrjxauoeyrbrmxhy`.

## Reglas de captura y privacidad
- Solo notificaciones del paquete Google Messages: `com.google.android.apps.messaging`.
- Solo formato completo de transferencia PAGOxMOVIL.
- Se ignoran ETECSA/saldo, otros paquetes, notificaciones incompletas y formatos desconocidos.
- No se solicita READ_SMS ni RECEIVE_SMS.
- No se guarda el texto completo de la notificación; solo los campos estructurados necesarios.
- El paquete origen es un filtro, no prueba criptográfica de autenticidad bancaria.

## Arquitectura ya creada
- `app/lib/main.dart`: inicio de sesión admin, panel de captura, cola y sincronización.
- `app/pubspec.yaml`: Flutter y Supabase Flutter con versión fijada.\n- `supabase/functions/cubared-transfer-sync/index.ts`: fuente versionada de la función Edge activa.
- `app/android/app/src/main/AndroidManifest.xml`: registro del NotificationListenerService.
- `MainActivity.kt`: puente Flutter/Android para consultar la cola, confirmar eventos y abrir ajustes.
- `TransferNotificationListener.kt`: escucha exclusivamente Google Messages.
- `PagoMovilParser.kt`: parser CubaRed independiente para PAGOxMOVIL.
- `TransferEventDatabase.kt`: SQLite local con claves únicas y cola persistente.
- La aplicación envía lotes de hasta 50 eventos a la función ya desplegada `cubared-transfer-sync`.
- Android WorkManager dispara sincronización inmediata tras cada notificación válida, mantiene un trabajo periódico de 15 minutos y aplica reintentos exponenciales cuando falla la red.\n- Los tokens de sesión necesarios para el trabajo en segundo plano se guardan con Android EncryptedSharedPreferences y se renuevan usando el refresh token; al cerrar sesión se borran.
- Los eventos locales solo se borran después de una respuesta del servidor distinta de RETRY.

## Backend existente verificado
- Tabla `public.cubared_transfer_events` creada y con RLS habilitado.
- Índice único por referencia bancaria y por pareja dispositivo/evento.
- Índice parcial para eventos pendientes.
- Trigger de conciliación al insertar eventos y al crear/actualizar solicitudes con referencia.
- Reconciliador con bloqueo transaccional, `FOR UPDATE SKIP LOCKED` y límite de 500 eventos por pasada.
- Función Edge `cubared-transfer-sync` activa, exige sesión de administrador y valida el número de cuenta receptora mediante configuración secreta del servidor.
- La función rechaza duplicados y devuelve RETRY en fallos de inserción para conservar el evento en la cola local.\n- La tabla de eventos tiene RLS activo y no expone políticas a usuarios finales; el acceso se realiza desde la función autenticada de servidor con privilegios de servicio.
- La conciliación no usa ventana de vencimiento ni compara el orden temporal de llegada y creación del pedido.

## Reglas de conciliación
- Tiempos guardados como UTC/timestamptz.
- La transferencia puede llegar antes o después de la solicitud.
- Comparación por referencia e importe; la cuenta receptora debe coincidir con la configuración privada del servidor.
- Referencias repetidas no se reutilizan.
- Los casos ambiguos o con cuenta distinta no se marcan como coincidencia.
- El reconciliador actual aprueba y activa el plan al encontrar una coincidencia única con cuenta receptora verificada. Esto depende de la notificación capturada y no constituye confirmación criptográfica del banco; debe probarse con operaciones controladas antes de usar en producción.

## Configuración y ejecución
1. Instalar Flutter SDK y Android SDK.
2. Completar los archivos de plataforma generados por `flutter create --platforms android .` dentro de `app/`, conservando el manifiesto y las clases Kotlin de esta carpeta.
3. Ejecutar `flutter pub get`.
4. Ejecutar con `--dart-define=SUPABASE_URL=...` y `--dart-define=SUPABASE_ANON_KEY=...`.
5. Iniciar sesión con una cuenta cuyo `app_metadata.role` sea `admin`.
6. Habilitar manualmente el acceso a notificaciones de CubaRed Automatización en Android.

Nunca incluir claves service_role, secretos del servidor, contraseñas ni el número completo de la cuenta receptora en el APK o Git.

## Verificaciones realizadas\n- Parser Kotlin compilado y probado con transferencia PAGOxMOVIL, importe con separadores, mensaje ETECSA y formato no reconocido.\n- Prueba transaccional de transferencia recibida antes del pedido: el evento quedó pendiente, al insertar el pedido se vinculó y el plan/solicitud pasó por la ruta de aprobación; toda la prueba terminó con ROLLBACK y se verificó que no quedaron filas de prueba.\n- Verificado que el endpoint Edge sigue activo y exige sesión de administrador.\n- No se ejecutó ninguna aprobación real ni se alteraron pedidos reales durante las pruebas.\n\n## Limitaciones de esta primera entrega
- Se añadió un workflow de GitHub Actions para generar el APK de release, ejecutar análisis Flutter y publicar el APK como artefacto. La compilación aún debe completarse correctamente en GitHub Actions.
- WorkManager funciona sin mantener abierta la pantalla, sujeto a las políticas de batería/red del fabricante. Android puede retrasar trabajos periódicos y no ejecuta trabajos mientras la aplicación esté en estado de 'forzar detención'; al abrirla de nuevo, el planificador se reactiva.\n- Antes de una prueba real hay que confirmar en los secretos de la función Edge que `CUBARED_CUP_RECEIVER_ACCOUNT` está configurado correctamente. No se debe poner ese número dentro del APK ni en Git.
- Las notificaciones agrupadas o recortadas que no contengan el formato completo se dejan fuera y requieren revisión de compatibilidad del formato.
