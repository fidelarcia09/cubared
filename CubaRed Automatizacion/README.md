# CubaRed Automatizacion

Aplicación Android independiente para capturar y conciliar notificaciones de transferencias destinadas a CubaRed.

## Alcance
- Proyecto nuevo de CubaRed; no reutilizar ni copiar la aplicación Gamevora.
- La implementación anterior de Gamevora se consulta únicamente como referencia técnica para identificar el origen de las notificaciones y el formato bancario.
- Esta carpeta contendrá el proyecto Android de automatización, separado de la aplicación principal que ya exista en android app/.
- Backend y autenticación conectados exclusivamente al proyecto Supabase de CubaRed: auocjrjxauoeyrbrmxhy.

## Captura permitida
- Origen Android esperado de Google Messages: com.google.android.apps.messaging.
- Procesar únicamente notificaciones publicadas por ese paquete y que coincidan con el formato completo de una transferencia PAGOxMOVIL.
- Ignorar mensajes de saldo móvil ETECSA, avisos de saldo, notificaciones incompletas y cualquier otro formato.
- No solicitar permisos de lectura de SMS ni guardar el texto completo de las notificaciones.
- La identificación del paquete de Google Messages es un filtro de origen, no una prueba criptográfica de que el pago sea auténtico.

## Datos de transferencia de referencia
El formato documentado de PAGOxMOVIL contiene teléfono del titular que realiza la transferencia, cuenta receptora, importe en CUP, número de transacción y fecha informada por el mensaje.
El parser nuevo se implementará específicamente para CubaRed y tendrá pruebas propias. No se copiarán clases, identificadores internos, configuración, credenciales ni lógica de negocio de Gamevora.

## Reglas de conciliación CubaRed
- Guardar los tiempos como instantes UTC (timestamptz en Supabase).
- No rechazar ni descartar una transferencia por ser anterior o posterior a la creación del pedido.
- Admitir eventos recibidos antes de que exista una solicitud coincidente; conservarlos para conciliarlos cuando llegue el pedido.
- Evitar duplicados por referencia bancaria y por identificador local del evento.
- Comparar importe, cuenta receptora configurada y referencia de transferencia; cualquier ambigüedad o discrepancia queda para revisión manual.
- Una coincidencia automática no debe aprobar por sí sola una solicitud ni activar un plan sin las validaciones y reglas del servidor.
- Los eventos procesados y las solicitudes completadas dejarán de aparecer en la lista de pendientes del administrador; los casos dudosos permanecerán pendientes.

## Estructura prevista
- android/: aplicación Android nueva de automatización.
- supabase/migrations/: esquema y funciones SQL de conciliación para CubaRed.
- supabase/functions/: endpoint autenticado para recibir eventos de la app y conciliar.
- docs/: especificación, privacidad, pruebas y despliegue.

No incluir claves secretas, service_role, contraseñas ni números completos de cuentas en el APK o en Git.