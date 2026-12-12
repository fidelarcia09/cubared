# CubaRed

Plataforma en desarrollo para que pequeños negocios cubanos puedan crear y administrar su propia tienda online.

## Estado actual

Esta entrega contiene una landing page responsive y una pantalla funcional de registro e inicio de sesión conectada a Supabase Auth. La creación y administración real de tiendas, catálogo, pagos y pedidos todavía están pendientes.

## Estructura del repositorio

- `index.html`: web pública de presentación (HTML, CSS y JavaScript).\n- `auth.html` y `auth.js`: registro, inicio de sesión, recuperación de contraseña y sesión con Supabase Auth.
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

## Requisitos de producto acordados

### Modelo de tiendas y planes (provisional)
- Cada cuenta comienza con una tienda gratuita de hasta 10 productos publicados.
- El plan Profesional amplía la capacidad del catálogo y ofrece mejores opciones de diseño y personalización.
- Negocio aumenta progresivamente la capacidad y las herramientas de gestión.
- Empresarial será el nivel superior, con la mayor capacidad y personalización más avanzada.
- Los límites exactos de los planes de pago, precios y periodicidad quedan pendientes de validación. No deben tratarse como compromisos definitivos.

### Calidad de las tiendas públicas
- Las tiendas deben sentirse como sitios comerciales completos y profesionales, no como landing pages genéricas.
- Diseño responsive y cuidado en móvil y escritorio, con identidad visual configurable por negocio.
- Catálogo con fotografías, precios, descripciones y categorías.
- Botón de contacto por WhatsApp que use el número configurado por el propietario de esa tienda.
- Sección de reseñas de clientes. La publicación de reseñas deberá tener controles básicos contra spam y abuso.
- Cada tienda y sus datos deben quedar aislados de las demás mediante autorización y controles de acceso en el backend.

### Arquitectura compartida
- La web y la futura app Android consumirán los mismos servicios/API y compartirán usuarios, tiendas, productos, pedidos y reseñas.
- La carpeta `android-app/` seguirá reservada exclusivamente para Flutter.
- El diseño visual de las tiendas se implementará como un sistema de plantillas/componentes de calidad, con opciones progresivas según el plan; no se limitará a cambiar colores o mostrar una página genérica.

## Próximos hitos

1. Validar la propuesta con comerciantes y conocer sus necesidades reales.
2. Definir la arquitectura del backend compartido y los contratos de API.
3. Definir los flujos de registro y creación de tienda.
4. Diseñar el panel de administración y el catálogo público.
5. Definir opciones de pago y operación compatibles con los países donde se utilizará el servicio.
6. Implementar web y Android conectados al mismo backend.

No se deben anunciar funcionalidades o precios como disponibles hasta que estén implementados y probados.
