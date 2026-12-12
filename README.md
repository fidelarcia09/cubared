# CubaRed

Plataforma en desarrollo para que pequeños negocios cubanos puedan crear y administrar su propia tienda online.

## Estado actual

Esta primera entrega contiene una landing page responsive de presentación. Es una interfaz visual inicial; todavía no incluye registro, creación real de tiendas, base de datos, pagos ni gestión funcional de pedidos.

## Estructura del repositorio

- `index.html`: web pública de presentación (HTML, CSS y JavaScript).
- `android-app/`: carpeta reservada exclusivamente para la futura aplicación Android desarrollada con Flutter.
- La web y Android compartirán el mismo backend y los mismos datos; Android no tendrá una base de datos independiente.

## Tecnologías previstas

- Web: HTML semántico, CSS responsive y JavaScript.
- Android: Flutter y Dart dentro de `android-app/`.
- Backend compartido: se definirá antes de implementar registro, tiendas y pedidos.

## Ejecutar la web localmente

Abre `index.html` en un navegador o sirve esta carpeta con cualquier servidor estático.

## Identidad visual

- Azul profundo: `#123B70`
- Rojo: `#D62839`
- Fondo claro: `#F5F7FA`

## Próximos hitos

1. Validar la propuesta con comerciantes y conocer sus necesidades reales.
2. Definir la arquitectura del backend compartido y los contratos de API.
3. Definir los flujos de registro y creación de tienda.
4. Diseñar el panel de administración y el catálogo público.
5. Definir opciones de pago y operación compatibles con los países donde se utilizará el servicio.
6. Implementar web y Android conectados al mismo backend.

No se deben anunciar funcionalidades o precios como disponibles hasta que estén implementados y probados.
