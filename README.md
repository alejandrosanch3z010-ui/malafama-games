# Mala Fama Games

Tienda en línea de videojuegos de **PlayStation 5** (físicos, digitales y tarjetas PSN) con carrito, pagos simulados, programa de puntos, preventas, panel de administración, reportes y API REST.

> **Proyecto escolar.** No es una tienda real: los pagos son simulados, no se cobra ni se envía nada y no se guardan datos de tarjetas. Los juegos y marcas pertenecen a sus dueños y se usan con fines educativos.

- **Institución:** Instituto Tecnológico Superior de Irapuato (ITESI) · Ingeniería en Informática
- **Equipo:** Mala Fama Crew
- **Tipo de proyecto:** Punto de Venta Personalizado (Proyecto 6)
- **Sistema publicado:** https://games.malafamacrew.com
- **Repositorio:** https://github.com/alejandrosanch3z010-ui/malafama-games

## Integrantes

| Nombre | Número de control |
|---|---|
| David Alejandro Sanchez Vital | IS23110831 |
| Brandon Cristóbal Olivares | IS23110021 |
| Alexis Antonio Mosqueda Vargas | IS23110759 |
| Juan Pablo González Martínez | IS23110457 |

## Objetivo

Desarrollar un punto de venta en línea especializado en juegos de PS5 que permita a los clientes buscar, comparar y comprar juegos en físico o digital, y al personal administrar el catálogo, el inventario, los pedidos y consultar reportes de ventas, con reglas de negocio, seguridad y una API REST.

**Características diferenciadoras** (Proyecto 6): programa de puntos de lealtad, preventas (apartados) con contador, venta de códigos digitales y tarjetas PSN, y política de devoluciones con cancelación controlada.

## Tecnologías

| Capa | Tecnología |
|---|---|
| Frontend | HTML5, CSS3, JavaScript (sin frameworks), Chart.js 4 para gráficas, GSAP 3.15 (Flip, DrawSVG, ScrambleText) para animaciones |
| API REST | PHP 8 con JSON, enrutador propio (`api/enrutador.php`) |
| Backend | PHP 8 + PDO (consultas parametrizadas) |
| Base de datos | MySQL / MariaDB (XAMPP) |
| Servidor | Apache (XAMPP en local, Hostinger en producción) |
| Control de versiones | Git + GitHub |

## Arquitectura

```text
USUARIO
   ↓
FRONTEND (páginas .php + js/api.js, js/catalogo.js, js/admin.js)
   ↓  fetch() con JSON y token CSRF
API REST (api/enrutador.php → api/recursos/*.php)
   ↓
BACKEND (includes/: reglas de negocio, sesiones, permisos, transacciones)
   ↓  PDO con consultas parametrizadas
BASE DE DATOS (MySQL / MariaDB)
```

El JavaScript del navegador nunca se conecta a la base de datos: todo pasa por la API, que valida, revisa permisos y aplica las reglas de negocio. Las páginas del cliente también funcionan sin JavaScript como respaldo, usando las mismas funciones del backend.

## Estructura

```text
malafama-games/
├── api/                  API REST
│   ├── enrutador.php     Enrutador
│   ├── nucleo.php        Respuestas JSON, errores, autenticación, permisos, validación, paginación
│   └── recursos/         Endpoints por recurso (api-auth.php, api-juegos.php, api-pedidos.php...)
├── includes/             Backend
│   ├── config.php        Lee el archivo .env
│   ├── db.php            Conexión PDO
│   ├── sesion.php        Sesión, CSRF, mensajes
│   ├── negocio.php       Roles/permisos, historial, venta, cancelación, envío, inventario
│   ├── logica-carrito.php Carrito, puntos, IVA, códigos
│   └── funciones.php     Búsqueda de juegos y componentes de interfaz
├── js/                   Frontend (api.js, catalogo.js, admin.js, animaciones.js, main.js, hero.js)
│   └── vendor/           Chart.js y GSAP (copias locales, funcionan sin internet)
├── css/                  Estilos
├── img/                  Logo, favicon y portadas
├── database/             schema.sql, seed.sql e INSTRUCCIONES.md
├── docs/                 api.md, database.md (diccionario de datos), diagrama-er.png, git.md
├── admin.php             Panel de administración
├── *.php                 Páginas de la tienda
├── .htaccess             Envía /api/... al enrutador y protege archivos
├── .env.example          Variables de entorno de ejemplo
└── .gitignore
```

## Requisitos

- XAMPP con PHP 8.0 o superior y MariaDB/MySQL (Apache con `mod_rewrite`, que XAMPP ya trae activo).
- Navegador actualizado (Chrome, Edge o Firefox).

## Instalación

### 1. Obtener el proyecto

Clona el repositorio dentro de `htdocs` (o descarga el ZIP desde GitHub y descomprímelo ahí):

```bash
cd C:\xampp\htdocs
git clone https://github.com/alejandrosanch3z010-ui/malafama-games.git
```

La carpeta debe quedar en `C:\xampp\htdocs\malafama-games`.

### 2. Encender el servidor

En el panel de control de XAMPP enciende **Apache** y **MySQL**. Los dos deben quedar en verde.

### 3. Crear la base de datos

1. Abre `http://localhost/phpmyadmin`.
2. Pestaña **Importar** → elige `database/schema.sql` → **Importar**. Crea la base `malafama_games` con sus 15 tablas (si ya existía, la borra y la vuelve a crear).
3. Selecciona la base `malafama_games` → **Importar** → elige `database/seed.sql` → **Importar**. Carga los juegos, usuarios y ventas de prueba.

El orden importa: primero `schema.sql` y después `seed.sql`. El `seed.sql` ya trae los tráileres de YouTube y recorre las fechas de las ventas de ejemplo para que la última sea de ayer (así el dashboard siempre muestra datos del mes). Si tu base ya estaba cargada y solo quieres agregar los tráileres, importa `database/trailers.sql`. Más detalle en [`database/INSTRUCCIONES.md`](database/INSTRUCCIONES.md).

### 4. Configurar el archivo `.env`

En la carpeta del proyecto, copia `.env.example` y renombra la copia a `.env`. Con la configuración normal de XAMPP (usuario `root` sin contraseña) no hay que cambiar nada; si tu MySQL tiene contraseña, escríbela en `DB_PASSWORD`.

### 5. Abrir la tienda

- Tienda: `http://localhost/malafama-games`
- Panel de administración: `http://localhost/malafama-games/admin.php` (entra con el usuario administrador de la tabla de **Usuarios de prueba**).

### Problemas comunes

| Problema | Solución |
|---|---|
| Error de conexión a la base de datos | Revisa que MySQL esté encendido y que los datos del `.env` sean correctos. |
| La base aparece vacía | Falta importar `seed.sql`, o se importó antes que `schema.sql`. |
| La API responde 404 | Revisa que el archivo `.htaccess` esté en la carpeta y que Apache tenga activo `mod_rewrite`. |
| Apache no enciende | Otro programa usa el puerto 80; ciérralo o cambia el puerto en XAMPP.

## Publicación en Hostinger

El sistema está publicado en **https://games.malafamacrew.com** (subdominio de `malafamacrew.com` en Hostinger).

1. **Subdominio:** hPanel → Dominios → Subdominios → crear `games`. Su carpeta queda en `public_html/games`.
2. **SSL:** hPanel → Seguridad → SSL: instalar el certificado gratuito para `games.malafamacrew.com`. El `.htaccess` manda todo a HTTPS (menos en `localhost`).
3. **Base de datos:** hPanel → Bases de datos → MySQL: crear la base y su usuario (Hostinger les pone un prefijo, por ejemplo `u123456789_mfgames`). En phpMyAdmin, entrar a esa base e importar **`database/hostinger.sql`**, que ya trae las tablas y los datos de prueba (Hostinger no permite `CREATE DATABASE`).
4. **Archivos:** subir a `public_html/games` todo el proyecto **menos** `.git/`, `database/`, `docs/`, `.vscode/` y el `.env` de la computadora.
5. **`.env` del servidor:** en `public_html/games` crear un `.env` (copia de `.env.example`) con los datos de la base de Hostinger y `APP_ENV=production`. Nunca se sube a Git.
6. **Probar:** abrir el sitio, iniciar sesión con los usuarios de prueba y revisar que `https://games.malafamacrew.com/.env` responda **403**.

## Variables de entorno

Se leen del archivo `.env` (no se sube a Git; se incluye `.env.example`):

```env
DB_HOST=127.0.0.1
DB_PORT=3306
DB_NAME=malafama_games
DB_USER=root
DB_PASSWORD=
APP_ENV=development
APP_ZONA_HORARIA=America/Mexico_City
```

## Usuarios de prueba

| Rol | Correo | Contraseña |
|---|---|---|
| Administrador | admin@malafama.mx | admin1234 |
| Empleado | empleado@malafama.mx | empleado1234 |
| Cliente | brandon@demo.mx, alexis@demo.mx, juanpablo@demo.mx, mariana@demo.mx, diego@demo.mx, fernanda@demo.mx, luis@demo.mx, valeria@demo.mx | demo1234 |

## Roles y permisos

| Permiso | Administrador | Empleado | Cliente |
|---|:---:|:---:|:---:|
| Comprar, lista de deseos, reseñas, su cuenta | ✅ | ✅ | ✅ |
| Ver panel, dashboard y reportes | ✅ | ✅ | ❌ |
| Ver todos los pedidos y avanzar envíos | ✅ | ✅ | ❌ |
| Ajustar existencias | ✅ | ✅ | ❌ |
| CRUD de juegos, precios y tarjetas PSN | ✅ | ❌ | ❌ |
| CRUD de géneros | ✅ | ❌ | ❌ |
| CRUD de usuarios y roles | ✅ | ❌ | ❌ |
| Cancelar ventas | ✅ | ❌ | ❌ |
| Historial de operaciones | ✅ | ❌ | ❌ |

Los permisos se revisan en el servidor en cada endpoint (`conPermiso()` en `api/nucleo.php`), no solo ocultando menús.

## Reglas de negocio

1. **No se vende sin existencias:** al pagar se bloquean las filas de inventario (`SELECT ... FOR UPDATE`) y se valida que alcance.
2. **Máximo 5 piezas por producto** en el carrito y nunca más de lo que hay en existencia.
3. **La venta es una transacción:** crear pedido + detalle + descontar inventario + registrar movimiento + códigos + puntos + historial; si algo falla, `ROLLBACK`.
4. **Total, IVA y folio automáticos:** los precios incluyen IVA (16 %), que se desglosa; cada venta recibe un folio único `MF-AAAA-000000`.
5. **Programa de puntos:** se gana el 5 % del precio de cada juego (las tarjetas PSN no generan puntos); cada punto vale $1 y con puntos se paga como máximo el 50 % del subtotal.
6. **Las ventas no se eliminan:** solo el administrador puede cancelarlas, con motivo, y únicamente si no han sido enviadas o entregadas. Al cancelar se regresa el inventario, se anulan los códigos y se revierten los puntos.
7. **El envío avanza en orden:** pagado → preparando → enviado (genera número de guía) → entregado. Los pedidos solo digitales se entregan al instante.
8. **Una reseña por cliente y juego**, de 1 a 5 estrellas; las preventas no se pueden reseñar hasta que salgan.
9. **Baja lógica:** juegos, géneros, usuarios y tarjetas no se borran, se desactivan; un género con juegos activos no se puede dar de baja y un administrador no puede darse de baja a sí mismo.
10. **Alerta de existencias bajas:** los juegos físicos con 5 piezas o menos aparecen en el dashboard y en el reporte de inventario.
11. **Precio de oferta** siempre menor al precio normal y mayor a 0.
12. **Tarjeta de prueba 0002:** cualquier tarjeta que termine en 0002 se rechaza, para demostrar un pago fallido.
13. **Versiones:** un juego puede venderse en varias versiones (Estándar, Deluxe, Ultimate...) y cada una en físico y/o digital, con su propio precio, existencia y contenido; no se puede repetir la misma versión en el mismo formato.

## Endpoints principales

Documentación completa en [`docs/api.md`](docs/api.md).

| Método | Endpoint | Permiso |
|---|---|---|
| POST | `/api/auth/login` | Público |
| POST | `/api/auth/registro` | Público |
| GET | `/api/juegos?q=&genero=&orden=&page=&limit=` | Público |
| POST / PUT / PATCH / DELETE | `/api/juegos[/{id}]` | Administrador |
| GET / POST / PUT / DELETE | `/api/generos[/{id}]` | Administrador (GET público) |
| GET / POST / PUT / PATCH / DELETE | `/api/usuarios[/{id}]` | Administrador |
| GET / POST / PATCH / DELETE | `/api/carrito[/{clave}]` | Público (sesión) |
| POST | `/api/pedidos` | Cliente autenticado |
| PATCH | `/api/pedidos/{id}/estado` | Administrador, empleado |
| POST | `/api/pedidos/{id}/cancelar` | Administrador |
| GET | `/api/dashboard` | Administrador, empleado |
| GET | `/api/reportes/ventas?desde=&hasta=` | Administrador, empleado |
| GET | `/api/historial` | Administrador |

### Cómo probar la API

Con el proyecto corriendo en XAMPP, las consultas públicas se pueden abrir directo en el navegador:

- Lista de juegos: `http://localhost/malafama-games/api/juegos`
- Búsqueda con paginación: `http://localhost/malafama-games/api/juegos?q=god&page=1&limit=5`
- Géneros: `http://localhost/malafama-games/api/generos`

La respuesta llega en formato JSON. Para probar las operaciones que modifican datos (`POST`, `PUT`, `PATCH`, `DELETE`) se usa Postman o la consola del navegador:

1. Inicia sesión en la tienda con el usuario que corresponda al permiso del endpoint (ver **Usuarios de prueba**).
2. Envía la petición con el encabezado `X-CSRF-Token` y la cookie de sesión.
3. Si el usuario no tiene permiso, la API lo rechaza aunque el botón no aparezca en pantalla, porque los permisos se revisan en el servidor.

Los parámetros, cuerpos y respuestas de cada endpoint están en [`docs/api.md`](docs/api.md).

## Seguridad

- Contraseñas con **bcrypt** (`password_hash`), nunca en texto plano.
- **Consultas parametrizadas** con PDO (sin concatenar datos del usuario) contra SQL Injection.
- Token **CSRF** en formularios y en el encabezado `X-CSRF-Token` de la API.
- Sesión con cookie `HttpOnly` y `SameSite=Lax`, `session_regenerate_id` al iniciar sesión.
- Salida escapada con `htmlspecialchars` contra XSS.
- Errores internos al registro del servidor; al usuario solo le llegan mensajes entendibles (nunca SQLSTATE, rutas ni contraseñas).
- Credenciales en `.env`, protegido por `.htaccess` y fuera de Git.
- Cuentas desactivadas no pueden iniciar sesión.

## La tienda

| Sección | Qué hace |
|---|---|
| **Inicio** (`index.php`) | Portada animada con GSAP, juegos destacados, ofertas, preventas con contador y colecciones. |
| **Catálogo** (`catalogo.php`) | Buscador y filtros por género, formato (físico o digital), precio, novedades y calificación, con paginación. |
| **Ficha del juego** (`juego.php`) | Sinopsis, tráiler de YouTube, capturas, idiomas, si requiere internet, versiones (Estándar, Deluxe, Ultimate) y existencias (disponible, pocas unidades, agotado o preventa). |
| **Carrito y pago** (`carrito.php`, `checkout.php`) | Máximo 5 piezas por producto, pago simulado con tarjeta, PayPal, Mercado Pago u OXXO Pay, uso de puntos y confirmación antes de pagar. |
| **Pedido** (`pedido.php`) | Folio `MF-AAAA-000000`, seguimiento del envío, IVA desglosado, puntos ganados y códigos digitales. |
| **Panel del cliente** (`cuenta.php`) | Historial de pedidos, envíos, códigos digitales, puntos, lista de deseos y datos de la cuenta. |
| **Otras páginas** | Tarjetas PSN, lista de deseos, reseñas, opiniones de la tienda, Términos, Devoluciones y Aviso de Privacidad. |

| | |
|---|---|
| ![Inicio](docs/capturas/01-inicio.webp) Inicio | ![Catálogo](docs/capturas/02-catalogo.webp) Catálogo con filtros |
| ![Ficha](docs/capturas/03-ficha.webp) Ficha del juego | ![Carrito](docs/capturas/04-carrito.webp) Carrito |
| ![Confirmar pago](docs/capturas/05-confirmar-pago.webp) Confirmación del pago | ![Aviso](docs/capturas/06-aviso-escolar.webp) Aviso de proyecto escolar |
| ![Pedido](docs/capturas/07-pedido.webp) Pedido confirmado | ![Panel del cliente](docs/capturas/08-panel-cliente.webp) Panel del cliente |

## Paneles de administración

Se entra en `admin.php`. Cada rol ve solo las secciones que su permiso le permite (ver **Roles y permisos**).

| Sección | Administrador | Empleado | Qué hace |
|---|:---:|:---:|---|
| Dashboard | ✅ | ✅ | Ventas y pedidos del mes, por enviar, clientes, gráficas de ventas, géneros y métodos de pago, y **alerta de existencias bajas** (también como número junto a Inventario en el menú). |
| Pedidos | ✅ | ✅ | Avanza el envío (pagado → preparando → enviado → entregado). Solo el administrador cancela. |
| Juegos | ✅ | — | Alta, edición y baja de juegos con sus versiones y formatos; el tráiler acepta el enlace completo de YouTube. |
| Géneros | ✅ | — | CRUD de géneros. |
| Inventario | ✅ | ✅ | Ajustes de existencias con su motivo y filtro de existencias bajas. |
| Usuarios | ✅ | — | Alta, edición, roles y desactivación de cuentas. |
| Tarjetas PSN | ✅ | — | Montos y existencias de tarjetas. |
| Reportes | ✅ | ✅ | Ventas por periodo, juegos más vendidos e inventario, con descarga en CSV. |
| Historial | ✅ | — | Quién hizo cada cambio, cuándo y qué valores tenía antes y después. |

| | |
|---|---|
| ![Dashboard](docs/capturas/09-dashboard.webp) Dashboard del administrador | ![Pedidos](docs/capturas/10-pedidos.webp) Pedidos |
| ![Juegos](docs/capturas/11-juegos.webp) CRUD de juegos | ![Editar juego](docs/capturas/12-editar-juego.webp) Editar juego |
| ![Inventario](docs/capturas/13-inventario.webp) Inventario | ![Reportes](docs/capturas/14-reportes.webp) Reportes |
| ![Historial](docs/capturas/15-historial.webp) Historial | ![Usuarios](docs/capturas/16-usuarios.webp) Usuarios |
| ![Panel del empleado](docs/capturas/17-panel-empleado.webp) Panel del empleado | ![Celular](docs/capturas/18-movil-inicio.webp) Vista en celular |
