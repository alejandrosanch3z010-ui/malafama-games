# Bitácora de pruebas — Mala Fama Games

Registro de las pruebas del sistema. Se ejecutan en local (XAMPP) con la base cargada desde `database/schema.sql` y `database/seed.sql`, y se repiten después de cada corrección.

**Cómo se llena:** en cada caso se anota lo que realmente pasó en *Resultado obtenido* y se cambia el *Estado* a  Pasa o  Falla. Si falla, se describe el error en la sección **Errores encontrados** y se corrige con un commit propio.

**Usuarios de prueba:** los de la tabla del [README](../README.md#usuarios-de-prueba) (administrador, empleado y clientes).

## 1. Pruebas funcionales

| # | Caso | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|
| 1 | Ver catálogo | Abrir `catalogo.php` | Se muestran los juegos activos con portada, precio y existencias | Se muestran los 21 juegos activos con portada, precio y existencias | Pasa |
| 2 | Buscar un juego | Escribir "god" en el buscador | Solo aparecen los juegos que coinciden | Aparece solo God of War Ragnarök | Pasa |
| 3 | Filtrar y ordenar | Elegir un género y ordenar por precio | La lista respeta el filtro y el orden | Aparecen el juego del genero elegido y con el precio ordenado de mayor a menor | Pasa |
| 4 | Paginación | Cambiar de página en el catálogo | Se muestran los siguientes juegos sin repetir | Se ven los juegos que sigen sin repeticiones | Pasa |
| 5 | Ficha del juego | Abrir un juego | Se ven sinopsis, tráiler, idiomas, versiones y existencias | Se ven sinopsis, idiomas, versiones y existencias. Corregido: los 21 juegos ya tienen tráiler y hay enlace de respaldo para verlo en YouTube | Pasa |
| 6 | Agregar al carrito | Agregar una edición al carrito | El carrito muestra el producto, la cantidad y el total | Muestra todo sin problema alguno | Pasa |
| 7 | Comprar | Pagar con un cliente de prueba | Se genera el pedido con folio y aparece en "Mis pedidos" | Se genera el pedido con folio y aparece en "Mis pedidos". Corregido: la confirmación ahora es una ventana con el diseño de la tienda («Sí, pagar» / «Cancelar») | Pasa |
| 8 | Lista de deseos | Agregar y quitar un juego de la lista | La lista se actualiza | Se agregó y se quitó Astro Bot; la lista se actualizó en ambos casos | Pasa |
| 9 | Reseña | Calificar un juego con un cliente | La reseña aparece y la calificación del juego se recalcula | La reseña aparece y la calificación del juego se recalcula | Pasa |
| 10 | Dashboard | Entrar al panel como administrador | Se ven los indicadores y las 2 gráficas con datos de la base | Se muestran los indicadores y las gráficas con datos de la base | Pasa |
| 11 | CRUD de juegos | Crear, editar y dar de baja un juego | Cada cambio se refleja en el catálogo | Se crea, edita y da de baja sin problema. Corregido: el tráiler acepta el enlace completo de YouTube (watch, youtu.be, shorts) y guarda solo el ID | Pasa |
| 12 | Reporte con fechas | Generar el reporte de ventas de un rango | Solo incluye ventas del rango y se descarga en CSV |  Se descargo el reporte sin ningun problema y lo mismo al generarlo | Pasa |
| 13 | Historial | Revisar el historial después de editar un juego | Aparece el cambio con usuario, acción y fecha | Si aparecen los datos sin ningun problema alguno | Pasa |

## 2. Validaciones

| # | Caso | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|
| 14 | Registro incompleto | Registrarse con campos vacíos | Muestra qué campos faltan y no crea la cuenta | No deja registrar si no se llenan los campos como es debido | Pasa |
| 15 | Correo repetido | Registrarse con un correo que ya existe | Muestra un mensaje y no crea la cuenta | No permite correctamente el que se cree una cuenta con el mismo correro | Pasa |
| 16 | Login incorrecto | Entrar con contraseña equivocada | Mensaje de error sin decir cuál dato falló | «El correo o la contraseña no coinciden.» (mismo mensaje con correo inexistente o contraseña equivocada) | Pasa |
| 17 | Precio inválido | Guardar un juego con precio 0 o negativo | No se guarda y se indica el error | No se guarda y aparece «El precio debe ser mayor a 0.» debajo del precio y en el aviso. Corregido: el aviso se veía detrás de la ventana de edición | Pasa |
| 18 | Oferta mayor al precio | Poner precio de oferta mayor al normal | No se guarda y se indica el error | Si muestra el error cometido | Pasa |

## 3. Reglas de negocio

| # | Regla | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|
| 19 | Máximo 5 piezas | Agregar 6 piezas del mismo producto | El carrito no permite más de 5 | Solo permite agregar 5 piezas de el producto | Pasa |
| 20 | Sin existencias no se vende | Comprar un juego físico con existencia 0 | La compra se rechaza | No deja agregar al carrito si el juego no tiene existencias  | Pasa |
| 21 | IVA y folio | Revisar un pedido nuevo | El IVA del 16 % aparece desglosado y el folio tiene el formato MF-AAAA-000000 | Si aparace todo como debe | Pasa |
| 22 | Puntos | Comprar un juego y luego pagar con puntos | Se gana el 5 % y con puntos se paga máximo el 50 % del subtotal | Sin problemas al pagar | Pasa |
| 23 | Cancelación | Cancelar un pedido pagado como administrador | Regresa el inventario, se anulan los códigos y se revierten los puntos | Si realiza la funcion | Pasa |
| 24 | Envío en orden | Avanzar un pedido de pagado a entregado | Pasa por preparando y enviado, y al enviarse genera número de guía | Realizo las funciones sin problemas | Pasa |
| 25 | Tarjeta de prueba 0002 | Pagar con una tarjeta que termine en 0002 | El pago se rechaza | El pago se rechaza. Corregido: el mensaje aparece dentro de «Método de pago» sin desacomodar el formulario | Pasa |
| 26 | Existencias bajas | Dejar un juego físico con 5 piezas o menos | Aparece en la alerta del dashboard | Corregido: aparece un aviso amarillo arriba del dashboard con los juegos y sus piezas, botón «Surtir inventario» y el número junto a Inventario en el menú | Pasa |

## 4. Transacción de la venta

| # | Caso | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|
| 27 | Venta completa | Comprar y revisar en phpMyAdmin | Se crean el pedido, su detalle, el movimiento de inventario, los puntos y el registro del historial | Si sale la informacion | Pasa |
| 28 | Venta que falla | Comprar con la tarjeta 0002 | No queda ningún registro a medias: ni pedido ni descuento de inventario | No se registro nada | Pasa |

## 5. Diseño responsivo y seguridad

| # | Caso | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|
| 29 | Celular | Abrir la tienda con DevTools a 375 px | Todo se lee y se usa sin desplazarse a los lados | Se ve sin problemas | Pasa |
| 30 | Escritorio | Abrir la tienda a 1366 px | El diseño se ve completo | Se ve sin problemas | Pasa |
| 31 | Archivo .env | Abrir `http://localhost/malafama-games/.env` | El servidor niega el acceso | El servidor si niega el acceso | Pasa |
| 32 | Contraseñas | Revisar la tabla `usuarios` en phpMyAdmin | Las contraseñas están cifradas (hash), no en texto | Las contraseñas si estan cifradas en hash | Pasa |

## 6. Pruebas de la API y permisos

Se prueban con el navegador y con Postman (ver la guía del [README](../README.md#cómo-probar-la-api)). En las peticiones que modifican datos se envían la cookie de sesión y el encabezado `X-CSRF-Token`.

| # | Endpoint | Usuario | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|
| 33 | `GET /api/juegos` | Sin sesión | Responde la lista de juegos en JSON | 200: lista en JSON con 12 juegos por página (21 en total, 2 páginas) | Pasa |
| 34 | `GET /api/juegos?q=god&page=1&limit=5` | Sin sesión | Responde solo los que coinciden, máximo 5 | 200: solo God of War Ragnarök; límite 5 | Pasa |
| 35 | `POST /api/juegos` | Sin sesión | La petición se rechaza por falta de sesión | 401: «Inicia sesión para continuar.» | Pasa |
| 36 | `POST /api/juegos` | Cliente | La petición se rechaza por falta de permiso | 403: «No tienes permiso para realizar esta operación.» | Pasa |
| 37 | `POST /api/juegos` | Administrador | El juego se crea y queda en el historial | 201: se creó el juego y aparece en el historial con el usuario administrador | Pasa |
| 38 | `POST /api/juegos` sin `X-CSRF-Token` | Administrador | La petición se rechaza | 403: «La sesión expiró o la petición no es válida.» No se creó nada | Pasa |
| 39 | `PATCH /api/pedidos/{id}/estado` | Empleado | El pedido avanza al siguiente estado | 200: el pedido pasó de Pagado a Preparando | Pasa |
| 40 | `POST /api/pedidos/{id}/cancelar` | Empleado | La petición se rechaza: solo el administrador cancela | 403: «No tienes permiso para realizar esta operación.» | Pasa |
| 41 | `POST /api/pedidos/{id}/cancelar` | Administrador | El pedido se cancela con su motivo | 200: el pedido quedó cancelado con su motivo; se regresó el inventario y se ajustaron los puntos | Pasa |
| 42 | `GET /api/reportes/ventas?desde=&hasta=` | Empleado | Responde las ventas del rango | 200: ventas del 1 de septiembre al 30 de noviembre agrupadas por día | Pasa |
| 43 | `GET /api/historial` | Empleado | La petición se rechaza: el historial es solo del administrador | 403: «No tienes permiso para realizar esta operación.» | Pasa |
| 44 | `GET /api/juegos/999999` | Sin sesión | Responde que el juego no existe, sin mostrar errores internos | 404: «El juego no existe.» Sin SQLSTATE ni rutas | Pasa |

## Errores encontrados

| Fecha | Caso | Descripción del error | Corrección (commit) |
|---|---|---|---|
| 29/11/2026 | 5 y 11 | Los juegos no tenían tráiler y el campo solo aceptaba el ID (con el enlace completo se cortaba) | Tráileres de YouTube: enlace completo y 21 tráileres |
| 29/11/2026 | 7 | La confirmación del pago usaba la ventana nativa del navegador | Confirmación y errores de pago con el diseño de la tienda |
| 29/11/2026 | 17 | El aviso del precio inválido quedaba detrás de la ventana de edición | Confirmación y errores de pago con el diseño de la tienda |
| 29/11/2026 | 25 | El mensaje del pago rechazado se metía en la cuadrícula y desacomodaba el formulario | Confirmación y errores de pago con el diseño de la tienda |
| 29/11/2026 | 26 | Las existencias bajas solo se veían como número en el indicador | Alerta de existencias bajas en el dashboard y el menú |
| 29/11/2026 | 10 | Al importar la base en otra fecha, el dashboard mostraba $0 en ventas del mes | Tráileres de YouTube: enlace completo y 21 tráileres (fechas al día en `seed.sql`) |
