-- ============================================================
--  Mala Fama Games — Base de datos para HOSTINGER (un solo archivo)
--  Hostinger no deja crear bases con SQL: primero se crea la base en
--  hPanel → Bases de datos → MySQL, y luego, en phpMyAdmin, se entra a
--  esa base y se importa ESTE archivo. Trae las tablas (schema.sql) y los
--  datos de prueba (seed.sql). Si se importa otra vez, borra y vuelve a
--  crear las tablas.
--  Se genera a partir de schema.sql y seed.sql: si esos cambian, regenerar.
-- ============================================================
SET NAMES utf8mb4;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS historial;
DROP TABLE IF EXISTS movimientos_inventario;
DROP TABLE IF EXISTS puntos_movimientos;
DROP TABLE IF EXISTS codigos_digitales;
DROP TABLE IF EXISTS pedido_detalle;
DROP TABLE IF EXISTS pedidos;
DROP TABLE IF EXISTS wishlist;
DROP TABLE IF EXISTS resenas_tienda;
DROP TABLE IF EXISTS resenas;
DROP TABLE IF EXISTS usuarios;
DROP TABLE IF EXISTS tarjetas_psn;
DROP TABLE IF EXISTS capturas;
DROP TABLE IF EXISTS ediciones;
DROP TABLE IF EXISTS juegos;
DROP TABLE IF EXISTS generos;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------- Catálogo ----------
CREATE TABLE generos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(40) NOT NULL UNIQUE,
    activo TINYINT(1) NOT NULL DEFAULT 1            -- baja lógica
);

CREATE TABLE juegos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    slug VARCHAR(80) NOT NULL UNIQUE,
    titulo VARCHAR(120) NOT NULL,
    genero_id INT NOT NULL,
    sinopsis TEXT NOT NULL,
    fecha_lanzamiento DATE NOT NULL,
    desarrollador VARCHAR(80) NOT NULL,
    clasificacion VARCHAR(10) NOT NULL,            -- ESRB: E, E10+, T, M, RP
    voces VARCHAR(120) NOT NULL,
    subtitulos VARCHAR(120) NOT NULL,
    requiere_internet TINYINT(1) NOT NULL DEFAULT 0,
    nota_internet VARCHAR(120) NULL,
    trailer_youtube VARCHAR(20) NULL,              -- ID del video (lo que va después de v=)
    portada VARCHAR(150) NULL,
    calificacion DECIMAL(2,1) NOT NULL DEFAULT 0,  -- se recalcula con las reseñas
    total_resenas INT NOT NULL DEFAULT 0,
    activo TINYINT(1) NOT NULL DEFAULT 1,          -- baja lógica
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_juego_genero FOREIGN KEY (genero_id) REFERENCES generos(id),
    CONSTRAINT chk_calificacion CHECK (calificacion BETWEEN 0 AND 5),
    INDEX idx_juegos_activo (activo),
    INDEX idx_juegos_fecha (fecha_lanzamiento)
);

-- Cada juego puede venderse en varias versiones (Estándar, Deluxe, Ultimate...)
-- y cada versión en físico, en digital o en ambos
CREATE TABLE ediciones (
    id INT AUTO_INCREMENT PRIMARY KEY,
    juego_id INT NOT NULL,
    version VARCHAR(40) NOT NULL DEFAULT 'Estándar',
    formato ENUM('fisico','digital') NOT NULL,
    precio DECIMAL(10,2) NOT NULL,
    precio_oferta DECIMAL(10,2) NULL,
    stock INT NOT NULL DEFAULT 0,
    incluye VARCHAR(255) NULL,                     -- contenido extra de la versión
    UNIQUE (juego_id, version, formato),           -- no se repite la misma versión en el mismo formato
    CONSTRAINT fk_edicion_juego FOREIGN KEY (juego_id) REFERENCES juegos(id) ON DELETE CASCADE,
    CONSTRAINT chk_precio CHECK (precio > 0),
    CONSTRAINT chk_oferta CHECK (precio_oferta IS NULL OR (precio_oferta > 0 AND precio_oferta < precio)),
    CONSTRAINT chk_stock CHECK (stock >= 0)
);

CREATE TABLE capturas (
    id INT AUTO_INCREMENT PRIMARY KEY,
    juego_id INT NOT NULL,
    ruta VARCHAR(150) NOT NULL,
    orden INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_captura_juego FOREIGN KEY (juego_id) REFERENCES juegos(id) ON DELETE CASCADE
);

CREATE TABLE tarjetas_psn (
    id INT AUTO_INCREMENT PRIMARY KEY,
    monto DECIMAL(10,2) NOT NULL,                  -- saldo que da la tarjeta
    precio DECIMAL(10,2) NOT NULL,                 -- lo que paga el cliente
    stock INT NOT NULL DEFAULT 0,
    activo TINYINT(1) NOT NULL DEFAULT 1,
    CONSTRAINT chk_tarjeta CHECK (monto > 0 AND precio > 0 AND stock >= 0)
);

-- ---------- Usuarios y roles ----------
CREATE TABLE usuarios (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,           -- bcrypt (password_hash de PHP)
    rol ENUM('admin','empleado','cliente') NOT NULL DEFAULT 'cliente',
    telefono VARCHAR(20) NULL,
    direccion VARCHAR(255) NULL,
    puntos INT NOT NULL DEFAULT 0,
    activo TINYINT(1) NOT NULL DEFAULT 1,          -- baja lógica: no se borran usuarios con pedidos
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_puntos CHECK (puntos >= 0),
    INDEX idx_usuarios_rol (rol)
);

CREATE TABLE resenas (
    id INT AUTO_INCREMENT PRIMARY KEY,
    juego_id INT NOT NULL,
    usuario_id INT NOT NULL,
    calificacion TINYINT NOT NULL,
    comentario TEXT NULL,
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (juego_id, usuario_id),                 -- una reseña por cliente y juego
    CONSTRAINT fk_resena_juego FOREIGN KEY (juego_id) REFERENCES juegos(id) ON DELETE CASCADE,
    CONSTRAINT fk_resena_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
    CONSTRAINT chk_resena CHECK (calificacion BETWEEN 1 AND 5)
);

CREATE TABLE resenas_tienda (
    id INT AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT NOT NULL UNIQUE,                -- una opinión por cliente
    calificacion TINYINT NOT NULL,
    comentario TEXT NULL,
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_opinion_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
    CONSTRAINT chk_opinion CHECK (calificacion BETWEEN 1 AND 5)
);

CREATE TABLE wishlist (
    usuario_id INT NOT NULL,
    juego_id INT NOT NULL,
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (usuario_id, juego_id),
    CONSTRAINT fk_deseo_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_deseo_juego FOREIGN KEY (juego_id) REFERENCES juegos(id) ON DELETE CASCADE
);

-- ---------- Ventas ----------
CREATE TABLE pedidos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    folio VARCHAR(20) NULL UNIQUE,                 -- MF-2026-000001
    usuario_id INT NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    descuento_puntos DECIMAL(10,2) NOT NULL DEFAULT 0,
    total DECIMAL(10,2) NOT NULL,
    iva DECIMAL(10,2) NOT NULL DEFAULT 0,          -- IVA 16% incluido en el total
    puntos_usados INT NOT NULL DEFAULT 0,
    puntos_ganados INT NOT NULL DEFAULT 0,
    metodo_pago ENUM('tarjeta','paypal','mercadopago','oxxo') NOT NULL,
    estado ENUM('pagado','preparando','enviado','entregado','cancelado') NOT NULL DEFAULT 'pagado',
    direccion_envio VARCHAR(255) NULL,
    numero_guia VARCHAR(40) NULL,
    motivo_cancelacion VARCHAR(255) NULL,
    cancelado_por INT NULL,
    fecha_cancelacion DATETIME NULL,
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_pedido_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
    CONSTRAINT fk_pedido_cancelo FOREIGN KEY (cancelado_por) REFERENCES usuarios(id),
    CONSTRAINT chk_totales CHECK (subtotal >= 0 AND total >= 0 AND descuento_puntos >= 0),
    INDEX idx_pedidos_creado (creado),
    INDEX idx_pedidos_estado (estado)
);

CREATE TABLE pedido_detalle (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pedido_id INT NOT NULL,
    edicion_id INT NULL,                           -- juego (físico o digital)
    tarjeta_id INT NULL,                           -- o tarjeta PSN
    cantidad INT NOT NULL DEFAULT 1,
    precio_unitario DECIMAL(10,2) NOT NULL,
    CONSTRAINT fk_detalle_pedido FOREIGN KEY (pedido_id) REFERENCES pedidos(id) ON DELETE CASCADE,
    CONSTRAINT fk_detalle_edicion FOREIGN KEY (edicion_id) REFERENCES ediciones(id),
    CONSTRAINT fk_detalle_tarjeta FOREIGN KEY (tarjeta_id) REFERENCES tarjetas_psn(id),
    CONSTRAINT chk_cantidad CHECK (cantidad > 0),
    CONSTRAINT chk_un_producto CHECK ((edicion_id IS NULL) <> (tarjeta_id IS NULL))
);

CREATE TABLE codigos_digitales (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pedido_detalle_id INT NOT NULL,
    codigo VARCHAR(40) NOT NULL UNIQUE,
    activo TINYINT(1) NOT NULL DEFAULT 1,          -- se desactiva si el pedido se cancela
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_codigo_detalle FOREIGN KEY (pedido_detalle_id) REFERENCES pedido_detalle(id) ON DELETE CASCADE
);

-- Programa de lealtad: puntos ganados (+) y usados (-)
CREATE TABLE puntos_movimientos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT NOT NULL,
    pedido_id INT NULL,
    puntos INT NOT NULL,
    concepto VARCHAR(120) NOT NULL,
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_puntos_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_puntos_pedido FOREIGN KEY (pedido_id) REFERENCES pedidos(id) ON DELETE SET NULL
);

-- Movimientos de inventario: ventas (-), cancelaciones (+) y ajustes manuales
CREATE TABLE movimientos_inventario (
    id INT AUTO_INCREMENT PRIMARY KEY,
    edicion_id INT NULL,
    tarjeta_id INT NULL,
    pedido_id INT NULL,
    usuario_id INT NULL,                           -- quién hizo el movimiento
    tipo ENUM('venta','cancelacion','ajuste') NOT NULL,
    cantidad INT NOT NULL,                         -- negativo = salida, positivo = entrada
    stock_resultante INT NOT NULL,
    nota VARCHAR(160) NULL,
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_mov_edicion FOREIGN KEY (edicion_id) REFERENCES ediciones(id),
    CONSTRAINT fk_mov_tarjeta FOREIGN KEY (tarjeta_id) REFERENCES tarjetas_psn(id),
    CONSTRAINT fk_mov_pedido FOREIGN KEY (pedido_id) REFERENCES pedidos(id) ON DELETE SET NULL,
    CONSTRAINT fk_mov_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
    INDEX idx_mov_creado (creado)
);

-- Historial (auditoría) de operaciones importantes
CREATE TABLE historial (
    id INT AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT NULL,                           -- quién la hizo (NULL = sistema)
    accion VARCHAR(40) NOT NULL,                   -- crear, editar, baja, cambiar_estado, cancelar, ajuste_stock...
    entidad VARCHAR(40) NOT NULL,                  -- juego, genero, usuario, pedido, edicion...
    entidad_id INT NULL,
    antes TEXT NULL,                               -- estado anterior (JSON)
    despues TEXT NULL,                             -- estado nuevo (JSON)
    ip VARCHAR(45) NULL,
    creado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_historial_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE SET NULL,
    INDEX idx_historial_creado (creado),
    INDEX idx_historial_entidad (entidad, entidad_id)
);


-- ============================================================
--  Datos de prueba (seed.sql)
-- ============================================================
SET NAMES utf8mb4;

INSERT INTO generos (id, nombre) VALUES
(1,'Acción'),(2,'Aventura'),(3,'RPG'),(4,'Deportes'),(5,'Terror'),(6,'Carreras'),(7,'Shooter'),(8,'Pelea');

INSERT INTO juegos (id, slug, titulo, genero_id, sinopsis, fecha_lanzamiento, desarrollador, clasificacion, voces, subtitulos, requiere_internet, nota_internet, calificacion, total_resenas) VALUES
(1,'marvels-wolverine','Marvel''s Wolverine',1,'Logan busca respuestas sobre su pasado mientras enfrenta una amenaza contra los mutantes. Combate brutal con garras, una historia oscura y locaciones como Madripoor, Canadá y Tokio, de los creadores de Marvel''s Spider-Man.','2026-09-15','Insomniac Games','M','Español (Latinoamérica), Inglés','Español, Inglés',0,NULL,4.7,58),
(2,'marvels-spider-man-2','Marvel''s Spider-Man 2',1,'Peter Parker y Miles Morales unen fuerzas en una Nueva York más grande que nunca para enfrentar a Kraven y la amenaza del simbionte Venom. Cambia entre ambos Spider-Man en cualquier momento.','2023-10-20','Insomniac Games','T','Español (Latinoamérica), Inglés','Español, Inglés',0,NULL,4.8,214),
(3,'god-of-war-ragnarok','God of War Ragnarök',1,'Kratos y Atreus recorren los nueve reinos en busca de respuestas mientras se acerca el Ragnarök. Combate intenso con el hacha Leviatán y las Espadas del Caos.','2022-11-09','Santa Monica Studio','M','Español (Latinoamérica), Inglés','Español, Inglés',0,NULL,4.9,301),
(4,'ghost-of-yotei','Ghost of Yōtei',1,'En el Japón de 1603, Atsu recorre las tierras alrededor del monte Yōtei en busca de venganza. Un mundo abierto con combate con katana y libertad para explorar.','2025-10-02','Sucker Punch Productions','M','Español (Latinoamérica), Inglés, Japonés','Español, Inglés',0,NULL,4.7,132),
(5,'astro-bot','Astro Bot',2,'Astro emprende una aventura de plataformas por más de 50 planetas para rescatar a su tripulación. Aprovecha al máximo el control DualSense.','2024-09-06','Team Asobi','E','Sin diálogos hablados','Español, Inglés',0,NULL,4.9,187),
(6,'horizon-forbidden-west','Horizon Forbidden West',3,'Aloy viaja al Oeste Prohibido, una frontera peligrosa llena de máquinas colosales y tribus desconocidas, para descubrir el origen de una plaga que amenaza a la Tierra.','2022-02-18','Guerrilla Games','T','Español (Latinoamérica), Inglés','Español, Inglés',0,NULL,4.6,145),
(7,'elden-ring','Elden Ring',3,'Explora las Tierras Intermedias, un vasto mundo de fantasía oscura creado por FromSoftware y George R. R. Martin. Combate exigente y total libertad para construir a tu personaje.','2022-02-25','FromSoftware','M','Inglés','Español, Inglés',0,'Solo para funciones en línea',4.8,256),
(8,'final-fantasy-vii-rebirth','Final Fantasy VII Rebirth',3,'Cloud y sus aliados escapan de Midgar y recorren un mundo abierto en la segunda parte de la reinvención de Final Fantasy VII, con combate en tiempo real y estrategia.','2024-02-29','Square Enix','T','Inglés, Japonés','Español, Inglés',0,NULL,4.6,98),
(9,'hogwarts-legacy','Hogwarts Legacy',3,'Vive tu propia historia como estudiante de Hogwarts en el siglo XIX. Aprende hechizos, prepara pociones y explora el castillo y sus alrededores.','2023-02-10','Avalanche Software','T','Español (Latinoamérica), Inglés','Español, Inglés',0,NULL,4.5,176),
(10,'ea-sports-fc-26','EA Sports FC 26',4,'La nueva temporada del futbol con clubes, ligas y jugadores oficiales. Modo Carrera, Ultimate Team y partidos en línea.','2025-09-26','EA Sports','E','Español (Latinoamérica), Inglés','Español, Inglés',0,'Solo para modos en línea y Ultimate Team',4.1,211),
(11,'nba-2k26','NBA 2K26',4,'El simulador de basquetbol con equipos y jugadores de la NBA, modo MyCAREER y la ciudad en línea.','2025-09-05','Visual Concepts','E','Inglés','Español, Inglés',0,'Solo para modos en línea',4.0,77),
(12,'gran-turismo-7','Gran Turismo 7',6,'El simulador de manejo de PlayStation con cientos de autos reales, pistas legendarias y opciones de personalización.','2022-03-04','Polyphony Digital','E','Español (Latinoamérica), Inglés','Español, Inglés',1,'Necesaria para la mayoría de los modos',4.5,119),
(13,'resident-evil-4','Resident Evil 4',5,'Leon S. Kennedy viaja a un pueblo rural de Europa para rescatar a la hija del presidente. Reinvención del clásico de terror y acción.','2023-03-24','Capcom','M','Español (Latinoamérica), Inglés','Español, Inglés',0,NULL,4.8,164),
(14,'silent-hill-2','Silent Hill 2',5,'James Sunderland llega al pueblo de Silent Hill tras recibir una carta de su esposa fallecida. Reinvención del clásico del terror psicológico.','2024-10-08','Bloober Team','M','Inglés','Español, Inglés',0,NULL,4.6,88),
(15,'the-last-of-us-part-i','The Last of Us Parte I',5,'Joel y Ellie cruzan unos Estados Unidos devastados por una pandemia. La historia original reconstruida para PS5.','2022-09-02','Naughty Dog','M','Español (Latinoamérica), Inglés','Español, Inglés',0,NULL,4.9,233),
(16,'call-of-duty-black-ops-6','Call of Duty: Black Ops 6',7,'Campaña de espionaje en los años 90, multijugador con movimiento omnidireccional y el modo Zombis.','2024-10-25','Treyarch','M','Español (Latinoamérica), Inglés','Español, Inglés',1,'Necesaria para instalar y jugar',4.2,190),
(17,'helldivers-2','Helldivers 2',7,'Únete a los Helldivers y defiende la Súper Tierra en misiones cooperativas de hasta 4 jugadores contra alienígenas y robots.','2024-02-08','Arrowhead Game Studios','M','Inglés','Español, Inglés',1,'Juego exclusivamente en línea',4.4,143),
(18,'mortal-kombat-1','Mortal Kombat 1',8,'Liu Kang renace el universo de Mortal Kombat. Peleas brutales, Fatalities y un nuevo sistema de personajes de apoyo.','2023-09-19','NetherRealm Studios','M','Español (Latinoamérica), Inglés','Español, Inglés',0,'Solo para modos en línea',4.3,102),
(19,'ratchet-and-clank-una-dimension-aparte','Ratchet & Clank: Una dimensión aparte',2,'Ratchet y Clank saltan entre dimensiones para detener al Doctor Nefarious. Acción y plataformas con cambios de mundo instantáneos.','2021-06-11','Insomniac Games','E10+','Español (Latinoamérica), Inglés','Español, Inglés',0,NULL,4.7,95),
(20,'grand-theft-auto-vi','Grand Theft Auto VI',1,'Lucia y Jason regresan a Vice City, en el estado de Leonida, en la entrega más ambiciosa de la saga Grand Theft Auto.','2026-11-19','Rockstar Games','RP','Por confirmar','Por confirmar',0,'Por confirmar',0,0),
(21,'phantom-blade-zero','Phantom Blade Zero',1,'Soul, un asesino de élite, busca a quien lo incriminó en un mundo de artes marciales oscuras con combate rápido y espectacular.','2026-10-29','S-Game','RP','Por confirmar','Por confirmar',0,'Por confirmar',0,0);

INSERT INTO ediciones (juego_id, formato, precio, precio_oferta, stock) VALUES
(1,'fisico',1599,NULL,12),(1,'digital',1599,NULL,999),
(2,'fisico',1099,799,20),(2,'digital',1099,799,999),
(3,'fisico',899,NULL,3),(3,'digital',899,NULL,999),
(4,'fisico',1599,NULL,8),(4,'digital',1599,NULL,999),
(5,'fisico',1199,NULL,0),(5,'digital',1199,NULL,999),
(6,'fisico',699,NULL,15),(6,'digital',699,NULL,999),
(7,'fisico',999,NULL,4),(7,'digital',999,NULL,999),
(8,'fisico',1299,899,6),(8,'digital',1299,899,999),
(9,'fisico',899,NULL,25),(9,'digital',899,449,999),
(10,'fisico',1399,NULL,30),(10,'digital',1399,NULL,999),
(11,'digital',1399,NULL,999),
(12,'fisico',899,NULL,10),(12,'digital',899,NULL,999),
(13,'fisico',799,NULL,9),(13,'digital',799,499,999),
(14,'fisico',1199,NULL,2),(14,'digital',1199,NULL,999),
(15,'fisico',999,NULL,7),(15,'digital',999,NULL,999),
(16,'fisico',1499,999,14),(16,'digital',1499,999,999),
(17,'digital',799,NULL,999),
(18,'fisico',999,599,5),(18,'digital',999,599,999),
(19,'fisico',699,NULL,11),(19,'digital',699,NULL,999),
(20,'fisico',1699,NULL,50),(20,'digital',1699,NULL,999),
(21,'fisico',1399,NULL,30),(21,'digital',1399,NULL,999);

INSERT INTO tarjetas_psn (monto, precio, stock) VALUES
(200,200,999),(300,300,999),(500,500,999),(1000,1000,999);

-- Portadas de los juegos (img/portadas/)
UPDATE juegos SET portada = CONCAT('img/portadas/', slug, '.webp')
WHERE slug IN ('marvels-wolverine','marvels-spider-man-2','god-of-war-ragnarok','ghost-of-yotei','astro-bot',
               'horizon-forbidden-west','elden-ring','final-fantasy-vii-rebirth','hogwarts-legacy','ea-sports-fc-26',
               'nba-2k26','gran-turismo-7','resident-evil-4','silent-hill-2','the-last-of-us-part-i',
               'call-of-duty-black-ops-6','helldivers-2','mortal-kombat-1','ratchet-and-clank-una-dimension-aparte',
               'grand-theft-auto-vi','phantom-blade-zero');

-- Versiones especiales (contenido de ejemplo con fines escolares)
INSERT INTO ediciones (juego_id, version, formato, precio, precio_oferta, stock, incluye) VALUES
(1,'Digital Deluxe','digital',1999,NULL,999,'Juego base, traje clásico de Wolverine, libro de arte digital y banda sonora digital'),
(2,'Digital Deluxe','digital',1399,NULL,999,'Juego base, 10 trajes adicionales, opciones extra de fotomodo y puntos de habilidad'),
(3,'Digital Deluxe','digital',1199,NULL,999,'Juego base, armaduras para Kratos y Atreus, libro de arte digital y banda sonora'),
(4,'Digital Deluxe','digital',1899,NULL,999,'Juego base, armadura y arco exclusivos, montura adicional y libro de arte digital'),
(7,'Shadow of the Erdtree','digital',1599,NULL,999,'Juego base y la expansión Shadow of the Erdtree'),
(8,'Digital Deluxe','digital',1599,NULL,999,'Juego base, libro de arte digital, minibanda sonora y accesorios de invocación'),
(10,'Ultimate','digital',1999,NULL,999,'Juego base, acceso anticipado de 3 días y puntos FC para Ultimate Team'),
(16,'Vault','digital',2099,NULL,999,'Juego base, pase de batalla BlackCell y paquete de operadores'),
(18,'Premium','digital',1599,NULL,999,'Juego base, Kombat Pack con personajes adicionales y acceso anticipado'),
(20,'Ultimate','fisico',2499,NULL,20,'Juego base en caja especial, contenido digital adicional y dinero para el modo en línea'),
(20,'Ultimate','digital',2299,NULL,999,'Juego base, contenido digital adicional y dinero para el modo en línea'),
(21,'Deluxe','digital',1799,NULL,999,'Juego base, trajes y armas adicionales y libro de arte digital');

INSERT INTO usuarios (id, nombre, email, password_hash, rol, telefono, direccion, creado) VALUES
(1,'Administrador Mala Fama','admin@malafama.mx','$2y$10$CovDzzlD82Acq2bC.nOAjefzFjIYHW09oyKYhgBbceDT8VNqV3EnO','admin',NULL,NULL,'2026-06-15 10:00:00'),
(2,'Empleado Mala Fama','empleado@malafama.mx','$2y$10$gX6wJry5.h4/vqPwtUNU0O8rGVCH56hvQrozaTmMoW5mgHDpipXiK','empleado',NULL,NULL,'2026-06-15 10:00:00'),
(3,'Brandon Olivares','brandon@demo.mx','$2y$10$d.IN8kgfd/uxmpa.iZDJdex11wUs.cfUfqsnqOunn.f9aukF4I5Bm','cliente','4621000000','Av. Guerrero 120, Centro, C.P. 36500, Irapuato, Guanajuato','2026-06-15 10:00:00'),
(4,'Alexis Mosqueda','alexis@demo.mx','$2y$10$d.IN8kgfd/uxmpa.iZDJdex11wUs.cfUfqsnqOunn.f9aukF4I5Bm','cliente','4621013579','Calle Juárez 45, Col. Las Plazas, C.P. 36500, Irapuato, Guanajuato','2026-06-15 10:00:00'),
(5,'Juan Pablo González','juanpablo@demo.mx','$2y$10$d.IN8kgfd/uxmpa.iZDJdex11wUs.cfUfqsnqOunn.f9aukF4I5Bm','cliente','4621027158','Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','2026-06-15 10:00:00'),
(6,'Mariana López','mariana@demo.mx','$2y$10$d.IN8kgfd/uxmpa.iZDJdex11wUs.cfUfqsnqOunn.f9aukF4I5Bm','cliente','4621040737','Calle Hidalgo 12, Centro, C.P. 36500, Irapuato, Guanajuato','2026-06-15 10:00:00'),
(7,'Diego Ramírez','diego@demo.mx','$2y$10$d.IN8kgfd/uxmpa.iZDJdex11wUs.cfUfqsnqOunn.f9aukF4I5Bm','cliente','4621054316','Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato','2026-06-15 10:00:00'),
(8,'Fernanda Cruz','fernanda@demo.mx','$2y$10$d.IN8kgfd/uxmpa.iZDJdex11wUs.cfUfqsnqOunn.f9aukF4I5Bm','cliente','4621067895','Calle Allende 77, San Miguelito, C.P. 36500, Irapuato, Guanajuato','2026-06-15 10:00:00'),
(9,'Luis Hernández','luis@demo.mx','$2y$10$d.IN8kgfd/uxmpa.iZDJdex11wUs.cfUfqsnqOunn.f9aukF4I5Bm','cliente','4621081474','Calle Morelos 5, Villas de Irapuato, C.P. 36500, Irapuato, Guanajuato','2026-06-15 10:00:00'),
(10,'Valeria Torres','valeria@demo.mx','$2y$10$d.IN8kgfd/uxmpa.iZDJdex11wUs.cfUfqsnqOunn.f9aukF4I5Bm','cliente','4621095053','Av. Revolución 88, El Carmen, C.P. 36500, Irapuato, Guanajuato','2026-06-15 10:00:00');

INSERT INTO resenas (juego_id, usuario_id, calificacion, comentario, creado) VALUES
(1,10,5,'De los mejores juegos que he jugado en PS5.','2026-08-23 18:00:00'),
(1,7,5,'De los mejores juegos que he jugado en PS5.','2026-07-15 08:00:00'),
(1,9,5,'Llegó rápido y el juego es buenísimo.','2026-04-10 04:00:00'),
(2,6,5,'Vale cada peso, 100% recomendado.','2026-07-03 23:00:00'),
(2,7,5,'Obra maestra, no lo pude soltar.','2026-08-08 20:00:00'),
(2,9,5,'Vale cada peso, 100% recomendado.','2026-05-30 08:00:00'),
(2,5,5,'Vale cada peso, 100% recomendado.','2026-08-30 18:00:00'),
(3,5,5,'Llegó rápido y el juego es buenísimo.','2026-03-22 04:00:00'),
(3,3,4,'Buena historia y se ve increíble en PS5.','2026-09-26 05:00:00'),
(3,10,5,'Llegó rápido y el juego es buenísimo.','2026-08-17 08:00:00'),
(3,9,5,'De los mejores juegos que he jugado en PS5.','2026-07-18 00:00:00'),
(3,4,5,'De los mejores juegos que he jugado en PS5.','2026-08-30 06:00:00'),
(3,6,5,'Llegó rápido y el juego es buenísimo.','2026-04-09 14:00:00'),
(4,8,4,'Muy buen juego, aunque tiene partes algo repetitivas.','2026-07-13 11:00:00'),
(4,9,4,'Muy buen juego, aunque tiene partes algo repetitivas.','2026-05-28 09:00:00'),
(4,3,4,'Divertido, aunque esperaba un poco más de contenido.','2026-08-30 22:00:00'),
(4,7,5,'Obra maestra, no lo pude soltar.','2026-05-12 18:00:00'),
(4,10,4,'Me gustó mucho, lo recomiendo.','2026-06-16 16:00:00'),
(4,4,4,'Muy buen juego, aunque tiene partes algo repetitivas.','2026-07-30 22:00:00'),
(5,4,5,'Obra maestra, no lo pude soltar.','2026-09-25 04:00:00'),
(5,8,5,'Vale cada peso, 100% recomendado.','2026-09-13 06:00:00'),
(5,9,5,'De los mejores juegos que he jugado en PS5.','2026-09-15 15:00:00'),
(6,5,4,'Divertido, aunque esperaba un poco más de contenido.','2026-08-21 19:00:00'),
(6,4,5,'De los mejores juegos que he jugado en PS5.','2026-06-07 18:00:00'),
(6,3,5,'Llegó rápido y el juego es buenísimo.','2026-03-31 20:00:00'),
(6,7,5,'Obra maestra, no lo pude soltar.','2026-05-26 23:00:00'),
(6,8,5,'Vale cada peso, 100% recomendado.','2026-05-22 06:00:00'),
(7,4,5,'De los mejores juegos que he jugado en PS5.','2026-09-22 04:00:00'),
(7,8,5,'Gráficos increíbles y una historia que atrapa.','2026-03-26 13:00:00'),
(7,5,5,'Vale cada peso, 100% recomendado.','2026-09-16 11:00:00'),
(7,3,5,'Vale cada peso, 100% recomendado.','2026-04-14 18:00:00'),
(7,7,5,'Obra maestra, no lo pude soltar.','2026-06-17 04:00:00'),
(8,6,4,'Buena historia y se ve increíble en PS5.','2026-09-21 06:00:00'),
(8,7,5,'Obra maestra, no lo pude soltar.','2026-08-19 12:00:00'),
(8,4,4,'Me gustó mucho, lo recomiendo.','2026-08-15 23:00:00'),
(8,5,4,'Me gustó mucho, lo recomiendo.','2026-08-04 10:00:00'),
(9,5,5,'Gráficos increíbles y una historia que atrapa.','2026-03-21 16:00:00'),
(9,6,5,'Llegó rápido y el juego es buenísimo.','2026-09-21 18:00:00'),
(9,7,5,'Llegó rápido y el juego es buenísimo.','2026-06-03 08:00:00'),
(9,8,5,'Obra maestra, no lo pude soltar.','2026-08-20 19:00:00'),
(9,10,4,'Me gustó mucho, lo recomiendo.','2026-05-13 14:00:00'),
(9,3,3,'Entretenido para un rato, nada del otro mundo.','2026-08-11 16:00:00'),
(10,7,4,'Muy buen juego, aunque tiene partes algo repetitivas.','2026-06-10 11:00:00'),
(10,10,4,'Divertido, aunque esperaba un poco más de contenido.','2026-04-15 21:00:00'),
(10,6,4,'Me gustó mucho, lo recomiendo.','2026-04-27 05:00:00'),
(10,9,4,'Me gustó mucho, lo recomiendo.','2026-06-21 17:00:00'),
(10,4,4,'Muy buen juego, aunque tiene partes algo repetitivas.','2026-05-02 23:00:00'),
(11,8,4,'Muy buen juego, aunque tiene partes algo repetitivas.','2026-05-25 14:00:00'),
(11,7,4,'Buena historia y se ve increíble en PS5.','2026-06-24 06:00:00'),
(11,6,3,'Tiene cosas buenas, pero le falta pulir detalles.','2026-03-14 06:00:00'),
(11,10,4,'Me gustó mucho, lo recomiendo.','2026-03-19 08:00:00'),
(11,3,3,'Está bien, pero no me convenció del todo.','2026-03-20 13:00:00'),
(11,5,3,'Está bien, pero no me convenció del todo.','2026-04-04 17:00:00'),
(12,9,5,'De los mejores juegos que he jugado en PS5.','2026-05-20 07:00:00'),
(12,7,3,'Tiene cosas buenas, pero le falta pulir detalles.','2026-06-24 16:00:00'),
(12,4,4,'Divertido, aunque esperaba un poco más de contenido.','2026-08-10 09:00:00'),
(12,6,4,'Muy buen juego, aunque tiene partes algo repetitivas.','2026-03-25 22:00:00'),
(12,3,5,'Obra maestra, no lo pude soltar.','2026-06-28 15:00:00'),
(13,8,5,'Gráficos increíbles y una historia que atrapa.','2026-06-05 04:00:00'),
(13,5,5,'Llegó rápido y el juego es buenísimo.','2026-09-18 10:00:00'),
(13,3,5,'Obra maestra, no lo pude soltar.','2026-06-22 11:00:00'),
(13,9,5,'Vale cada peso, 100% recomendado.','2026-05-06 20:00:00'),
(14,10,5,'De los mejores juegos que he jugado en PS5.','2026-04-06 17:00:00'),
(14,3,4,'Me gustó mucho, lo recomiendo.','2026-04-21 11:00:00'),
(14,6,5,'Llegó rápido y el juego es buenísimo.','2026-08-23 11:00:00'),
(14,8,4,'Me gustó mucho, lo recomiendo.','2026-03-26 04:00:00'),
(14,9,5,'De los mejores juegos que he jugado en PS5.','2026-06-14 07:00:00'),
(14,7,4,'Me gustó mucho, lo recomiendo.','2026-07-21 12:00:00'),
(15,6,5,'Vale cada peso, 100% recomendado.','2026-08-14 19:00:00'),
(15,10,4,'Divertido, aunque esperaba un poco más de contenido.','2026-07-29 12:00:00'),
(15,9,5,'Vale cada peso, 100% recomendado.','2026-08-19 18:00:00'),
(15,3,5,'Gráficos increíbles y una historia que atrapa.','2026-08-10 17:00:00'),
(16,10,4,'Divertido, aunque esperaba un poco más de contenido.','2026-06-08 09:00:00'),
(16,6,3,'Tiene cosas buenas, pero le falta pulir detalles.','2026-04-23 22:00:00'),
(16,4,5,'Vale cada peso, 100% recomendado.','2026-03-12 17:00:00'),
(16,9,4,'Muy buen juego, aunque tiene partes algo repetitivas.','2026-08-21 15:00:00'),
(16,8,5,'Vale cada peso, 100% recomendado.','2026-03-25 05:00:00'),
(16,3,2,'No me gustó tanto como esperaba.','2026-08-27 05:00:00'),
(17,10,5,'Vale cada peso, 100% recomendado.','2026-03-16 00:00:00'),
(17,3,5,'De los mejores juegos que he jugado en PS5.','2026-09-07 09:00:00'),
(17,4,5,'Llegó rápido y el juego es buenísimo.','2026-08-02 22:00:00'),
(18,6,5,'Obra maestra, no lo pude soltar.','2026-04-23 05:00:00'),
(18,10,4,'Me gustó mucho, lo recomiendo.','2026-03-23 06:00:00'),
(18,9,4,'Muy buen juego, aunque tiene partes algo repetitivas.','2026-07-23 05:00:00'),
(18,4,5,'De los mejores juegos que he jugado en PS5.','2026-08-19 19:00:00'),
(18,7,5,'Obra maestra, no lo pude soltar.','2026-05-23 14:00:00'),
(19,7,4,'Divertido, aunque esperaba un poco más de contenido.','2026-03-11 23:00:00'),
(19,4,5,'Obra maestra, no lo pude soltar.','2026-09-12 22:00:00'),
(19,10,5,'Gráficos increíbles y una historia que atrapa.','2026-07-08 17:00:00');

INSERT INTO resenas_tienda (usuario_id, calificacion, comentario, creado) VALUES
(3,5,'Muy buena atención, mi código digital llegó al momento.','2026-09-20 18:00:00'),
(4,5,'Los precios están muy bien y el envío fue rápido.','2026-09-17 18:00:00'),
(5,4,'Buena tienda, me gustaría que hubiera más juegos en físico.','2026-09-14 18:00:00'),
(6,5,'Súper fácil comprar desde el cel.','2026-09-11 18:00:00'),
(7,4,'Todo bien con mi pedido, lo recomiendo.','2026-09-08 18:00:00');

-- Ventas de julio a septiembre de 2026
INSERT INTO pedidos (id, folio, usuario_id, subtotal, descuento_puntos, total, iva, puntos_usados, puntos_ganados, metodo_pago, estado, direccion_envio, numero_guia, motivo_cancelacion, cancelado_por, fecha_cancelacion, creado) VALUES
(1,'MF-2026-000001',6,3097.00,0.00,3097.00,427.17,0,152,'tarjeta','entregado','Mariana López · Calle Hidalgo 12, Centro, C.P. 36500, Irapuato, Guanajuato','MF4783282371',NULL,NULL,NULL,'2026-07-02 01:45:28'),
(2,'MF-2026-000002',6,799.00,0.00,799.00,110.21,0,39,'mercadopago','entregado',NULL,NULL,NULL,NULL,NULL,'2026-07-02 07:09:49'),
(3,'MF-2026-000003',7,1898.00,0.00,1898.00,261.79,0,93,'paypal','entregado','Diego Ramírez · Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato','MF4276774225',NULL,NULL,NULL,'2026-07-04 02:19:12'),
(4,'MF-2026-000004',5,799.00,0.00,799.00,110.21,0,39,'oxxo','entregado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF1010688299',NULL,NULL,NULL,'2026-07-05 00:35:15'),
(5,'MF-2026-000005',10,2847.00,0.00,2847.00,392.69,0,140,'mercadopago','entregado','Valeria Torres · Av. Revolución 88, El Carmen, C.P. 36500, Irapuato, Guanajuato','MF6006712540',NULL,NULL,NULL,'2026-07-05 05:35:56'),
(6,'MF-2026-000006',3,1399.00,0.00,1399.00,192.97,0,59,'oxxo','entregado',NULL,NULL,NULL,NULL,NULL,'2026-07-06 17:23:46'),
(7,'MF-2026-000007',5,1398.00,39.00,1359.00,187.45,39,68,'tarjeta','entregado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF3298832008',NULL,NULL,NULL,'2026-07-11 21:40:40'),
(8,'MF-2026-000008',5,599.00,0.00,599.00,82.62,0,29,'paypal','entregado',NULL,NULL,NULL,NULL,NULL,'2026-07-12 01:17:33'),
(9,'MF-2026-000009',10,1599.00,0.00,1599.00,220.55,0,79,'tarjeta','entregado','Valeria Torres · Av. Revolución 88, El Carmen, C.P. 36500, Irapuato, Guanajuato','MF2594244861',NULL,NULL,NULL,'2026-07-12 04:38:14'),
(10,'MF-2026-000010',8,2697.00,0.00,2697.00,372.00,0,132,'paypal','entregado','Fernanda Cruz · Calle Allende 77, San Miguelito, C.P. 36500, Irapuato, Guanajuato','MF4332267733',NULL,NULL,NULL,'2026-07-14 06:51:06'),
(11,'MF-2026-000011',9,599.00,0.00,599.00,82.62,0,29,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-07-15 08:55:35'),
(12,'MF-2026-000012',7,1599.00,0.00,1599.00,220.55,0,69,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-07-17 08:47:02'),
(13,'MF-2026-000013',10,2598.00,0.00,2598.00,358.34,0,128,'oxxo','entregado',NULL,NULL,NULL,NULL,NULL,'2026-07-18 10:44:57'),
(14,'MF-2026-000014',7,1798.00,162.00,1636.00,225.66,162,88,'mercadopago','entregado','Diego Ramírez · Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato','MF6524489052',NULL,NULL,NULL,'2026-07-20 05:58:37'),
(15,'MF-2026-000015',3,999.00,0.00,999.00,137.79,0,49,'paypal','entregado','Brandon Olivares · Av. Guerrero 120, Centro, C.P. 36500, Irapuato, Guanajuato','MF4177766310',NULL,NULL,NULL,'2026-07-20 23:12:20'),
(16,'MF-2026-000016',4,899.00,0.00,899.00,124.00,0,44,'mercadopago','entregado',NULL,NULL,NULL,NULL,NULL,'2026-07-22 20:29:41'),
(17,'MF-2026-000017',4,599.00,44.00,555.00,76.55,44,29,'tarjeta','entregado','Alexis Mosqueda · Calle Juárez 45, Col. Las Plazas, C.P. 36500, Irapuato, Guanajuato','MF1012319948',NULL,NULL,NULL,'2026-07-23 19:02:44'),
(18,'MF-2026-000018',3,2897.00,0.00,2897.00,399.59,0,142,'tarjeta','entregado','Brandon Olivares · Av. Guerrero 120, Centro, C.P. 36500, Irapuato, Guanajuato','MF5466112528',NULL,NULL,NULL,'2026-07-24 21:20:52'),
(19,'MF-2026-000019',5,999.00,0.00,999.00,137.79,0,49,'tarjeta','entregado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF8563598250',NULL,NULL,NULL,'2026-07-24 23:18:27'),
(20,'MF-2026-000020',6,799.00,0.00,799.00,110.21,0,39,'tarjeta','entregado','Mariana López · Calle Hidalgo 12, Centro, C.P. 36500, Irapuato, Guanajuato','MF5866150367',NULL,NULL,NULL,'2026-07-30 11:02:43'),
(21,'MF-2026-000021',5,2797.00,0.00,2797.00,385.79,0,137,'oxxo','entregado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF5304547137',NULL,NULL,NULL,'2026-07-31 08:59:32'),
(22,'MF-2026-000022',5,3797.00,283.00,3514.00,484.69,283,137,'oxxo','entregado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF2107573994',NULL,NULL,NULL,'2026-08-01 21:09:53'),
(23,'MF-2026-000023',3,699.00,250.00,449.00,61.93,250,34,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-03 11:23:54'),
(24,'MF-2026-000024',9,2498.00,29.00,2469.00,340.55,29,108,'oxxo','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-03 18:13:19'),
(25,'MF-2026-000025',6,2497.00,0.00,2497.00,344.41,0,122,'tarjeta','entregado','Mariana López · Calle Hidalgo 12, Centro, C.P. 36500, Irapuato, Guanajuato','MF7107455017',NULL,NULL,NULL,'2026-08-03 19:09:33'),
(26,'MF-2026-000026',7,899.00,0.00,899.00,124.00,0,44,'paypal','entregado','Diego Ramírez · Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato','MF9465780076',NULL,NULL,NULL,'2026-08-03 21:50:03'),
(27,'MF-2026-000027',3,4097.00,0.00,4097.00,565.10,0,152,'tarjeta','entregado','Brandon Olivares · Av. Guerrero 120, Centro, C.P. 36500, Irapuato, Guanajuato','MF3505638644',NULL,NULL,NULL,'2026-08-04 01:02:22'),
(28,'MF-2026-000028',3,899.00,0.00,899.00,124.00,0,44,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-04 02:24:40'),
(29,'MF-2026-000029',8,799.00,132.00,667.00,92.00,132,39,'oxxo','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-05 04:08:52'),
(30,'MF-2026-000030',3,599.00,230.00,369.00,50.90,230,29,'tarjeta','entregado','Brandon Olivares · Av. Guerrero 120, Centro, C.P. 36500, Irapuato, Guanajuato','MF6488239617',NULL,NULL,NULL,'2026-08-10 01:06:37'),
(31,'MF-2026-000031',9,1798.00,108.00,1690.00,233.10,108,88,'oxxo','entregado','Luis Hernández · Calle Morelos 5, Villas de Irapuato, C.P. 36500, Irapuato, Guanajuato','MF3280718956',NULL,NULL,NULL,'2026-08-10 05:39:41'),
(32,'MF-2026-000032',7,599.00,0.00,599.00,82.62,0,29,'paypal','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-10 09:50:06'),
(33,'MF-2026-000033',9,1399.00,0.00,1399.00,192.97,0,69,'mercadopago','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-10 20:50:20'),
(34,'MF-2026-000034',4,1199.00,29.00,1170.00,161.38,29,44,'paypal','entregado','Alexis Mosqueda · Calle Juárez 45, Col. Las Plazas, C.P. 36500, Irapuato, Guanajuato','MF2470847566',NULL,NULL,NULL,'2026-08-12 03:12:03'),
(35,'MF-2026-000035',3,2598.00,0.00,2598.00,358.34,0,113,'mercadopago','entregado','Brandon Olivares · Av. Guerrero 120, Centro, C.P. 36500, Irapuato, Guanajuato','MF1124368368',NULL,NULL,NULL,'2026-08-12 10:28:28'),
(36,'MF-2026-000036',6,2598.00,0.00,2598.00,358.34,0,0,'mercadopago','cancelado',NULL,NULL,'Cancelado a petición del cliente',1,'2026-08-14 02:59:28','2026-08-12 23:59:28'),
(37,'MF-2026-000037',6,1798.00,0.00,1798.00,248.00,0,78,'mercadopago','entregado','Mariana López · Calle Hidalgo 12, Centro, C.P. 36500, Irapuato, Guanajuato','MF6384615338',NULL,NULL,NULL,'2026-08-13 05:43:09'),
(38,'MF-2026-000038',8,699.00,0.00,699.00,96.41,0,34,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-13 22:48:19'),
(39,'MF-2026-000039',7,999.00,0.00,999.00,137.79,0,0,'oxxo','cancelado',NULL,NULL,'Cancelado a petición del cliente',1,'2026-08-15 04:26:06','2026-08-14 01:26:06'),
(40,'MF-2026-000040',8,899.00,0.00,899.00,124.00,0,44,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-15 14:33:56'),
(41,'MF-2026-000041',7,2397.00,0.00,2397.00,330.62,0,117,'mercadopago','entregado','Diego Ramírez · Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato','MF9147513885',NULL,NULL,NULL,'2026-08-15 20:19:29'),
(42,'MF-2026-000042',10,2797.00,347.00,2450.00,337.93,347,137,'tarjeta','entregado','Valeria Torres · Av. Revolución 88, El Carmen, C.P. 36500, Irapuato, Guanajuato','MF1247156864',NULL,NULL,NULL,'2026-08-17 11:37:54'),
(43,'MF-2026-000043',7,1398.00,278.00,1120.00,154.48,278,68,'paypal','entregado','Diego Ramírez · Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato','MF7690505172',NULL,NULL,NULL,'2026-08-18 09:51:49'),
(44,'MF-2026-000044',7,999.00,0.00,999.00,137.79,0,49,'mercadopago','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-19 17:20:26'),
(45,'MF-2026-000045',7,1599.00,117.00,1482.00,204.41,117,79,'mercadopago','entregado','Diego Ramírez · Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato','MF4941325052',NULL,NULL,NULL,'2026-08-19 23:09:40'),
(46,'MF-2026-000046',5,999.00,0.00,999.00,137.79,0,0,'paypal','cancelado',NULL,NULL,'Cancelado a petición del cliente',1,'2026-08-21 05:02:58','2026-08-20 02:02:58'),
(47,'MF-2026-000047',8,799.00,0.00,799.00,110.21,0,39,'oxxo','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-21 01:27:49'),
(48,'MF-2026-000048',10,899.00,0.00,899.00,124.00,0,0,'paypal','cancelado',NULL,NULL,'Cancelado a petición del cliente',1,'2026-08-22 20:15:24','2026-08-21 17:15:24'),
(49,'MF-2026-000049',5,3197.00,0.00,3197.00,440.97,0,147,'tarjeta','entregado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF1008167877',NULL,NULL,NULL,'2026-08-23 03:20:58'),
(50,'MF-2026-000050',10,999.00,137.00,862.00,118.90,137,49,'mercadopago','entregado',NULL,NULL,NULL,NULL,NULL,'2026-08-25 15:04:43'),
(51,'MF-2026-000051',10,3196.00,49.00,3147.00,434.07,49,156,'mercadopago','entregado','Valeria Torres · Av. Revolución 88, El Carmen, C.P. 36500, Irapuato, Guanajuato','MF5122602062',NULL,NULL,NULL,'2026-08-30 04:23:54'),
(52,'MF-2026-000052',6,1399.00,430.00,969.00,133.66,430,69,'mercadopago','entregado','Mariana López · Calle Hidalgo 12, Centro, C.P. 36500, Irapuato, Guanajuato','MF7441604736',NULL,NULL,NULL,'2026-08-30 06:05:21'),
(53,'MF-2026-000053',3,999.00,0.00,999.00,137.79,0,49,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-01 00:20:45'),
(54,'MF-2026-000054',5,899.00,0.00,899.00,124.00,0,44,'tarjeta','entregado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF5417746290',NULL,NULL,NULL,'2026-09-03 09:53:20'),
(55,'MF-2026-000055',5,2797.00,0.00,2797.00,385.79,0,137,'mercadopago','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-04 10:49:21'),
(56,'MF-2026-000056',6,1399.00,0.00,1399.00,192.97,0,69,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-05 16:45:54'),
(57,'MF-2026-000057',5,1399.00,465.00,934.00,128.83,465,69,'paypal','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-06 07:46:05'),
(58,'MF-2026-000058',7,4196.00,0.00,4196.00,578.76,0,206,'tarjeta','entregado','Diego Ramírez · Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato','MF8605639975',NULL,NULL,NULL,'2026-09-08 22:10:00'),
(59,'MF-2026-000059',4,1199.00,0.00,1199.00,165.38,0,59,'tarjeta','entregado','Alexis Mosqueda · Calle Juárez 45, Col. Las Plazas, C.P. 36500, Irapuato, Guanajuato','MF3987134879',NULL,NULL,NULL,'2026-09-10 17:44:20'),
(60,'MF-2026-000060',8,1998.00,156.00,1842.00,254.07,156,98,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-10 23:01:11'),
(61,'MF-2026-000061',4,2099.00,103.00,1996.00,275.31,103,79,'mercadopago','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-11 15:46:14'),
(62,'MF-2026-000062',6,699.00,0.00,699.00,96.41,0,34,'tarjeta','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-13 08:12:02'),
(63,'MF-2026-000063',5,1398.00,0.00,1398.00,192.83,0,68,'tarjeta','entregado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF1035487806',NULL,NULL,NULL,'2026-09-16 01:05:35'),
(64,'MF-2026-000064',6,4797.00,0.00,4797.00,661.66,0,237,'tarjeta','entregado','Mariana López · Calle Hidalgo 12, Centro, C.P. 36500, Irapuato, Guanajuato','MF6805921625',NULL,NULL,NULL,'2026-09-16 23:48:02'),
(65,'MF-2026-000065',5,2298.00,0.00,2298.00,316.97,0,113,'tarjeta','enviado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF2650933434',NULL,NULL,NULL,'2026-09-19 00:25:57'),
(66,'MF-2026-000066',6,1648.00,0.00,1648.00,227.31,0,81,'paypal','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-19 00:47:11'),
(67,'MF-2026-000067',10,799.00,0.00,799.00,110.21,0,39,'tarjeta','enviado','Valeria Torres · Av. Revolución 88, El Carmen, C.P. 36500, Irapuato, Guanajuato','MF1828931933',NULL,NULL,NULL,'2026-09-20 03:30:25'),
(68,'MF-2026-000068',7,899.00,285.00,614.00,84.69,285,44,'tarjeta','enviado','Diego Ramírez · Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato','MF9535849508',NULL,NULL,NULL,'2026-09-20 23:21:42'),
(69,'MF-2026-000069',5,599.00,250.00,349.00,48.14,250,29,'tarjeta','enviado','Juan Pablo González · Blvd. Díaz Ordaz 900, Jardines, C.P. 36500, Irapuato, Guanajuato','MF5302908484',NULL,NULL,NULL,'2026-09-21 04:05:02'),
(70,'MF-2026-000070',3,1199.00,191.00,1008.00,139.03,191,59,'paypal','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-24 01:01:02'),
(71,'MF-2026-000071',8,3297.00,0.00,3297.00,454.76,0,162,'tarjeta','preparando','Fernanda Cruz · Calle Allende 77, San Miguelito, C.P. 36500, Irapuato, Guanajuato',NULL,NULL,NULL,NULL,'2026-09-24 01:03:51'),
(72,'MF-2026-000072',7,3097.00,0.00,3097.00,427.17,0,152,'oxxo','preparando','Diego Ramírez · Av. Reforma 300, Los Fresnos, C.P. 36500, Irapuato, Guanajuato',NULL,NULL,NULL,NULL,'2026-09-25 06:11:00'),
(73,'MF-2026-000073',10,2197.00,0.00,2197.00,303.03,0,107,'mercadopago','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-25 16:31:37'),
(74,'MF-2026-000074',4,4197.00,79.00,4118.00,568.00,79,197,'tarjeta','pagado','Alexis Mosqueda · Calle Juárez 45, Col. Las Plazas, C.P. 36500, Irapuato, Guanajuato',NULL,NULL,NULL,NULL,'2026-09-26 01:29:49'),
(75,'MF-2026-000075',10,699.00,302.00,397.00,54.76,302,34,'tarjeta','pagado','Valeria Torres · Av. Revolución 88, El Carmen, C.P. 36500, Irapuato, Guanajuato',NULL,NULL,NULL,NULL,'2026-09-26 09:07:01'),
(76,'MF-2026-000076',10,2697.00,0.00,2697.00,372.00,0,132,'tarjeta','pagado','Valeria Torres · Av. Revolución 88, El Carmen, C.P. 36500, Irapuato, Guanajuato',NULL,NULL,NULL,NULL,'2026-09-26 14:41:48'),
(77,'MF-2026-000077',3,3696.00,0.00,3696.00,509.79,0,181,'oxxo','pagado','Brandon Olivares · Av. Guerrero 120, Centro, C.P. 36500, Irapuato, Guanajuato',NULL,NULL,NULL,NULL,'2026-09-27 03:28:19'),
(78,'MF-2026-000078',9,1898.00,157.00,1741.00,240.14,157,93,'oxxo','entregado',NULL,NULL,NULL,NULL,NULL,'2026-09-27 22:41:58');

INSERT INTO pedido_detalle (id, pedido_id, edicion_id, tarjeta_id, cantidad, precio_unitario) VALUES
(1,1,10,NULL,1,1199.00),
(2,1,19,NULL,1,1399.00),
(3,1,25,NULL,1,499.00),
(4,2,4,NULL,1,799.00),
(5,3,28,NULL,1,999.00),
(6,3,17,NULL,1,899.00),
(7,4,3,NULL,1,799.00),
(8,5,18,NULL,1,449.00),
(9,5,26,NULL,2,1199.00),
(10,6,10,NULL,1,1199.00),
(11,6,NULL,1,1,200.00),
(12,7,11,NULL,2,699.00),
(13,8,34,NULL,1,599.00),
(14,9,7,NULL,1,1599.00),
(15,10,28,NULL,1,999.00),
(16,10,36,NULL,1,699.00),
(17,10,29,NULL,1,999.00),
(18,11,34,NULL,1,599.00),
(19,12,21,NULL,1,1399.00),
(20,12,NULL,1,1,200.00),
(21,13,8,NULL,1,1599.00),
(22,13,14,NULL,1,999.00),
(23,14,15,NULL,2,899.00),
(24,15,30,NULL,1,999.00),
(25,16,6,NULL,1,899.00),
(26,17,33,NULL,1,599.00),
(27,18,32,NULL,1,799.00),
(28,18,35,NULL,1,699.00),
(29,18,20,NULL,1,1399.00),
(30,19,28,NULL,1,999.00),
(31,20,24,NULL,1,799.00),
(32,21,33,NULL,2,599.00),
(33,21,2,NULL,1,1599.00),
(34,22,5,NULL,2,899.00),
(35,22,28,NULL,1,999.00),
(36,22,NULL,4,1,1000.00),
(37,23,36,NULL,1,699.00),
(38,24,14,NULL,1,999.00),
(39,24,10,NULL,1,1199.00),
(40,24,NULL,2,1,300.00),
(41,25,12,NULL,1,699.00),
(42,25,32,NULL,1,799.00),
(43,25,13,NULL,1,999.00),
(44,26,5,NULL,1,899.00),
(45,27,26,NULL,2,1199.00),
(46,27,12,NULL,1,699.00),
(47,27,NULL,4,1,1000.00),
(48,28,16,NULL,1,899.00),
(49,29,32,NULL,1,799.00),
(50,30,33,NULL,1,599.00),
(51,31,15,NULL,2,899.00),
(52,32,34,NULL,1,599.00),
(53,33,20,NULL,1,1399.00),
(54,34,15,NULL,1,899.00),
(55,34,NULL,2,1,300.00),
(56,35,19,NULL,1,1399.00),
(57,35,16,NULL,1,899.00),
(58,35,NULL,2,1,300.00),
(59,36,8,NULL,1,1599.00),
(60,36,29,NULL,1,999.00),
(61,37,3,NULL,2,799.00),
(62,37,NULL,1,1,200.00),
(63,38,12,NULL,1,699.00),
(64,39,29,NULL,1,999.00),
(65,40,23,NULL,1,899.00),
(66,41,12,NULL,1,699.00),
(67,41,3,NULL,1,799.00),
(68,41,5,NULL,1,899.00),
(69,42,5,NULL,1,899.00),
(70,42,13,NULL,1,999.00),
(71,42,6,NULL,1,899.00),
(72,43,11,NULL,2,699.00),
(73,44,14,NULL,1,999.00),
(74,45,7,NULL,1,1599.00),
(75,46,31,NULL,1,999.00),
(76,47,4,NULL,1,799.00),
(77,48,6,NULL,1,899.00),
(78,49,21,NULL,1,1399.00),
(79,49,24,NULL,2,799.00),
(80,49,NULL,1,1,200.00),
(81,50,29,NULL,1,999.00),
(82,51,4,NULL,1,799.00),
(83,51,34,NULL,1,599.00),
(84,51,15,NULL,2,899.00),
(85,52,39,NULL,1,1399.00),
(86,53,14,NULL,1,999.00),
(87,54,5,NULL,1,899.00),
(88,55,31,NULL,1,999.00),
(89,55,32,NULL,1,799.00),
(90,55,14,NULL,1,999.00),
(91,56,21,NULL,1,1399.00),
(92,57,20,NULL,1,1399.00),
(93,58,26,NULL,1,1199.00),
(94,58,28,NULL,2,999.00),
(95,58,29,NULL,1,999.00),
(96,59,26,NULL,1,1199.00),
(97,60,32,NULL,1,799.00),
(98,60,10,NULL,1,1199.00),
(99,61,8,NULL,1,1599.00),
(100,61,NULL,3,1,500.00),
(101,62,36,NULL,1,699.00),
(102,63,35,NULL,2,699.00),
(103,64,1,NULL,1,1599.00),
(104,64,7,NULL,2,1599.00),
(105,65,40,NULL,1,1399.00),
(106,65,17,NULL,1,899.00),
(107,66,27,NULL,1,1199.00),
(108,66,18,NULL,1,449.00),
(109,67,3,NULL,1,799.00),
(110,68,17,NULL,1,899.00),
(111,69,33,NULL,1,599.00),
(112,70,27,NULL,1,1199.00),
(113,71,13,NULL,1,999.00),
(114,71,37,NULL,1,1699.00),
(115,71,33,NULL,1,599.00),
(116,72,2,NULL,1,1599.00),
(117,72,33,NULL,1,599.00),
(118,72,22,NULL,1,899.00),
(119,73,16,NULL,1,899.00),
(120,73,34,NULL,1,599.00),
(121,73,12,NULL,1,699.00),
(122,74,7,NULL,2,1599.00),
(123,74,32,NULL,1,799.00),
(124,74,NULL,1,1,200.00),
(125,75,11,NULL,1,699.00),
(126,76,11,NULL,1,699.00),
(127,76,4,NULL,1,799.00),
(128,76,10,NULL,1,1199.00),
(129,77,6,NULL,1,899.00),
(130,77,22,NULL,2,899.00),
(131,77,30,NULL,1,999.00),
(132,78,12,NULL,1,699.00),
(133,78,27,NULL,1,1199.00);

INSERT INTO codigos_digitales (pedido_detalle_id, codigo, activo, creado) VALUES
(1,'QT7J-8PW7-8ZZP',1,'2026-07-02 01:45:28'),
(3,'NZUN-HMN2-3BFR',1,'2026-07-02 01:45:28'),
(4,'C6MV-298W-5NVB',1,'2026-07-02 07:09:49'),
(8,'HNC8-K3KE-PVUW',1,'2026-07-05 05:35:56'),
(10,'JY58-Y5V3-WLUH',1,'2026-07-06 17:23:46'),
(11,'U9LV-ZMH5-DA7S',1,'2026-07-06 17:23:46'),
(13,'WQN3-QEB8-UMPM',1,'2026-07-12 01:17:33'),
(16,'QMT7-5S3F-BGG6',1,'2026-07-14 06:51:06'),
(17,'FS5T-VNCS-6UFN',1,'2026-07-14 06:51:06'),
(18,'L78K-DLEE-DYTJ',1,'2026-07-15 08:55:35'),
(19,'JXHU-NXLF-A9QY',1,'2026-07-17 08:47:02'),
(20,'PDTM-3F62-CHDR',1,'2026-07-17 08:47:02'),
(21,'GQSH-94R9-ZPXL',1,'2026-07-18 10:44:57'),
(22,'U6RF-3A87-2VP5',1,'2026-07-18 10:44:57'),
(25,'U882-ESVN-SJZ3',1,'2026-07-22 20:29:41'),
(27,'49GM-TDBD-FQHB',1,'2026-07-24 21:20:52'),
(29,'5L5P-MYBV-BE5Z',1,'2026-07-24 21:20:52'),
(33,'6E76-UZF2-FVVC',1,'2026-07-31 08:59:32'),
(36,'GUQQ-37JX-PRYU',1,'2026-08-01 21:09:53'),
(37,'PXTZ-RA9R-SDD7',1,'2026-08-03 11:23:54'),
(38,'DZDL-ZW8Y-PJ4L',1,'2026-08-03 18:13:19'),
(39,'BKWS-FAU9-GLM9',1,'2026-08-03 18:13:19'),
(40,'9AK3-EU3P-59BR',1,'2026-08-03 18:13:19'),
(41,'GEQR-Y84T-BARQ',1,'2026-08-03 19:09:33'),
(42,'DFG8-7QJL-S2NH',1,'2026-08-03 19:09:33'),
(46,'WW3X-6BHK-VFSM',1,'2026-08-04 01:02:22'),
(47,'Q9X7-RMXN-B4ZY',1,'2026-08-04 01:02:22'),
(48,'F7PP-RA2C-VQAS',1,'2026-08-04 02:24:40'),
(49,'X375-VBZH-KYCJ',1,'2026-08-05 04:08:52'),
(52,'97XJ-4B78-PWWL',1,'2026-08-10 09:50:06'),
(53,'34PN-PFFE-8M95',1,'2026-08-10 20:50:20'),
(55,'AMLN-CSH9-42C5',1,'2026-08-12 03:12:03'),
(57,'BCSW-F9D3-8ZUE',1,'2026-08-12 10:28:28'),
(58,'22VN-WP6J-QCCN',1,'2026-08-12 10:28:28'),
(59,'QNCS-32T6-4VA7',0,'2026-08-12 23:59:28'),
(60,'6ZXZ-PGSD-8FWH',0,'2026-08-12 23:59:28'),
(62,'VFKV-4E24-WHYH',1,'2026-08-13 05:43:09'),
(63,'UXGX-TVM3-RKC3',1,'2026-08-13 22:48:19'),
(64,'VMGM-568N-AB8L',0,'2026-08-14 01:26:06'),
(65,'9RGG-AGFM-ULVA',1,'2026-08-15 14:33:56'),
(66,'27M5-SBH8-L4S3',1,'2026-08-15 20:19:29'),
(71,'EYQY-4S7C-89F9',1,'2026-08-17 11:37:54'),
(73,'V2TE-U4ME-UV74',1,'2026-08-19 17:20:26'),
(75,'QA6X-LXMZ-8NHH',0,'2026-08-20 02:02:58'),
(76,'JJR7-UHF8-UXSZ',1,'2026-08-21 01:27:49'),
(77,'ZHQ6-479N-WKVB',0,'2026-08-21 17:15:24'),
(78,'JGQE-A37X-ZJNC',1,'2026-08-23 03:20:58'),
(80,'K8L6-8BXD-WYRN',1,'2026-08-23 03:20:58'),
(81,'QJNM-7HVB-49WL',1,'2026-08-25 15:04:43'),
(82,'4HZ5-HNM7-RFHG',1,'2026-08-30 04:23:54'),
(83,'9YWP-DTTS-UZQA',1,'2026-08-30 04:23:54'),
(86,'LXM9-PBMN-T5RR',1,'2026-09-01 00:20:45'),
(88,'UFCJ-Q9W6-RSJ6',1,'2026-09-04 10:49:21'),
(89,'3XEU-XNNS-HR8T',1,'2026-09-04 10:49:21'),
(90,'DQ5D-UJW7-Y4B7',1,'2026-09-04 10:49:21'),
(91,'G5AL-DKP2-AYU7',1,'2026-09-05 16:45:54'),
(92,'4CQ7-WVGR-BC8U',1,'2026-09-06 07:46:05'),
(95,'DJ5Y-RTVN-7FU4',1,'2026-09-08 22:10:00'),
(97,'XDD3-3ZAB-GFMB',1,'2026-09-10 23:01:11'),
(98,'F6GB-XW8S-VETD',1,'2026-09-10 23:01:11'),
(99,'RLY5-PCBU-2D2X',1,'2026-09-11 15:46:14'),
(100,'QN2P-FD9V-8TJ3',1,'2026-09-11 15:46:14'),
(101,'42V9-8LKD-ANUQ',1,'2026-09-13 08:12:02'),
(105,'QWB7-8HJU-HV5U',1,'2026-09-19 00:25:57'),
(107,'T6TG-8NDM-4G4E',1,'2026-09-19 00:47:11'),
(108,'U9RW-JW8B-9MLS',1,'2026-09-19 00:47:11'),
(112,'PT5P-KVNJ-FPUF',1,'2026-09-24 01:01:02'),
(116,'5ZSN-HG7Y-QMAJ',1,'2026-09-25 06:11:00'),
(119,'W7LZ-PPM2-9CF4',1,'2026-09-25 16:31:37'),
(120,'6WXX-EMMA-25M8',1,'2026-09-25 16:31:37'),
(121,'UMZJ-KRKL-P29H',1,'2026-09-25 16:31:37'),
(123,'7HSX-9CR2-GGVT',1,'2026-09-26 01:29:49'),
(124,'F9AS-NY6F-L8XY',1,'2026-09-26 01:29:49'),
(127,'A5SH-USMP-LAKF',1,'2026-09-26 14:41:48'),
(128,'9L3M-5TPB-HXET',1,'2026-09-26 14:41:48'),
(129,'VHQL-PEH5-273U',1,'2026-09-27 03:28:19'),
(132,'AEAE-4AY3-RY7T',1,'2026-09-27 22:41:58'),
(133,'CAG5-VLF9-XNY5',1,'2026-09-27 22:41:58');

INSERT INTO movimientos_inventario (edicion_id, tarjeta_id, pedido_id, usuario_id, tipo, cantidad, stock_resultante, nota, creado) VALUES
(10,NULL,1,6,'venta',-1,1003,NULL,'2026-07-02 01:45:28'),
(19,NULL,1,6,'venta',-1,31,NULL,'2026-07-02 01:45:28'),
(25,NULL,1,6,'venta',-1,999,NULL,'2026-07-02 01:45:28'),
(4,NULL,2,6,'venta',-1,1002,NULL,'2026-07-02 07:09:49'),
(28,NULL,3,7,'venta',-1,12,NULL,'2026-07-04 02:19:12'),
(17,NULL,3,7,'venta',-1,27,NULL,'2026-07-04 02:19:12'),
(3,NULL,4,5,'venta',-1,24,NULL,'2026-07-05 00:35:15'),
(18,NULL,5,10,'venta',-1,1000,NULL,'2026-07-05 05:35:56'),
(26,NULL,5,10,'venta',-2,6,NULL,'2026-07-05 05:35:56'),
(10,NULL,6,3,'venta',-1,1002,NULL,'2026-07-06 17:23:46'),
(NULL,1,6,3,'venta',-1,998,NULL,'2026-07-06 17:23:46'),
(11,NULL,7,5,'venta',-2,19,NULL,'2026-07-11 21:40:40'),
(34,NULL,8,5,'venta',-1,1003,NULL,'2026-07-12 01:17:33'),
(7,NULL,9,10,'venta',-1,13,NULL,'2026-07-12 04:38:14'),
(28,NULL,10,8,'venta',-1,11,NULL,'2026-07-14 06:51:06'),
(36,NULL,10,8,'venta',-1,1001,NULL,'2026-07-14 06:51:06'),
(29,NULL,10,8,'venta',-1,1001,NULL,'2026-07-14 06:51:06'),
(34,NULL,11,9,'venta',-1,1002,NULL,'2026-07-15 08:55:35'),
(21,NULL,12,7,'venta',-1,1001,NULL,'2026-07-17 08:47:02'),
(NULL,1,12,7,'venta',-1,997,NULL,'2026-07-17 08:47:02'),
(8,NULL,13,10,'venta',-1,1000,NULL,'2026-07-18 10:44:57'),
(14,NULL,13,10,'venta',-1,1003,NULL,'2026-07-18 10:44:57'),
(15,NULL,14,7,'venta',-2,11,NULL,'2026-07-20 05:58:37'),
(30,NULL,15,3,'venta',-1,15,NULL,'2026-07-20 23:12:20'),
(6,NULL,16,4,'venta',-1,1001,NULL,'2026-07-22 20:29:41'),
(33,NULL,17,4,'venta',-1,11,NULL,'2026-07-23 19:02:44'),
(32,NULL,18,3,'venta',-1,1004,NULL,'2026-07-24 21:20:52'),
(35,NULL,18,3,'venta',-1,13,NULL,'2026-07-24 21:20:52'),
(20,NULL,18,3,'venta',-1,1001,NULL,'2026-07-24 21:20:52'),
(28,NULL,19,5,'venta',-1,10,NULL,'2026-07-24 23:18:27'),
(24,NULL,20,6,'venta',-1,11,NULL,'2026-07-30 11:02:43'),
(33,NULL,21,5,'venta',-2,9,NULL,'2026-07-31 08:59:32'),
(2,NULL,21,5,'venta',-1,1000,NULL,'2026-07-31 08:59:32'),
(5,NULL,22,5,'venta',-2,7,NULL,'2026-08-01 21:09:53'),
(28,NULL,22,5,'venta',-1,9,NULL,'2026-08-01 21:09:53'),
(NULL,4,22,5,'venta',-1,998,NULL,'2026-08-01 21:09:53'),
(36,NULL,23,3,'venta',-1,1000,NULL,'2026-08-03 11:23:54'),
(14,NULL,24,9,'venta',-1,1002,NULL,'2026-08-03 18:13:19'),
(10,NULL,24,9,'venta',-1,1001,NULL,'2026-08-03 18:13:19'),
(NULL,2,24,9,'venta',-1,998,NULL,'2026-08-03 18:13:19'),
(12,NULL,25,6,'venta',-1,1004,NULL,'2026-08-03 19:09:33'),
(32,NULL,25,6,'venta',-1,1003,NULL,'2026-08-03 19:09:33'),
(13,NULL,25,6,'venta',-1,6,NULL,'2026-08-03 19:09:33'),
(5,NULL,26,7,'venta',-1,6,NULL,'2026-08-03 21:50:03'),
(26,NULL,27,3,'venta',-2,4,NULL,'2026-08-04 01:02:22'),
(12,NULL,27,3,'venta',-1,1003,NULL,'2026-08-04 01:02:22'),
(NULL,4,27,3,'venta',-1,997,NULL,'2026-08-04 01:02:22'),
(16,NULL,28,3,'venta',-1,1001,NULL,'2026-08-04 02:24:40'),
(32,NULL,29,8,'venta',-1,1002,NULL,'2026-08-05 04:08:52'),
(33,NULL,30,3,'venta',-1,8,NULL,'2026-08-10 01:06:37'),
(15,NULL,31,9,'venta',-2,9,NULL,'2026-08-10 05:39:41'),
(34,NULL,32,7,'venta',-1,1001,NULL,'2026-08-10 09:50:06'),
(20,NULL,33,9,'venta',-1,1000,NULL,'2026-08-10 20:50:20'),
(15,NULL,34,4,'venta',-1,8,NULL,'2026-08-12 03:12:03'),
(NULL,2,34,4,'venta',-1,997,NULL,'2026-08-12 03:12:03'),
(19,NULL,35,3,'venta',-1,30,NULL,'2026-08-12 10:28:28'),
(16,NULL,35,3,'venta',-1,1000,NULL,'2026-08-12 10:28:28'),
(NULL,2,35,3,'venta',-1,996,NULL,'2026-08-12 10:28:28'),
(8,NULL,36,6,'venta',-1,999,NULL,'2026-08-12 23:59:28'),
(29,NULL,36,6,'venta',-1,1000,NULL,'2026-08-12 23:59:28'),
(3,NULL,37,6,'venta',-2,22,NULL,'2026-08-13 05:43:09'),
(NULL,1,37,6,'venta',-1,996,NULL,'2026-08-13 05:43:09'),
(12,NULL,38,8,'venta',-1,1002,NULL,'2026-08-13 22:48:19'),
(29,NULL,39,7,'venta',-1,999,NULL,'2026-08-14 01:26:06'),
(8,NULL,36,1,'cancelacion',1,1000,'Cancelación del pedido','2026-08-14 02:59:28'),
(29,NULL,36,1,'cancelacion',1,1000,'Cancelación del pedido','2026-08-14 02:59:28'),
(29,NULL,39,1,'cancelacion',1,1001,'Cancelación del pedido','2026-08-15 04:26:06'),
(23,NULL,40,8,'venta',-1,999,NULL,'2026-08-15 14:33:56'),
(12,NULL,41,7,'venta',-1,1001,NULL,'2026-08-15 20:19:29'),
(3,NULL,41,7,'venta',-1,21,NULL,'2026-08-15 20:19:29'),
(5,NULL,41,7,'venta',-1,5,NULL,'2026-08-15 20:19:29'),
(5,NULL,42,10,'venta',-1,4,NULL,'2026-08-17 11:37:54'),
(13,NULL,42,10,'venta',-1,5,NULL,'2026-08-17 11:37:54'),
(6,NULL,42,10,'venta',-1,1000,NULL,'2026-08-17 11:37:54'),
(11,NULL,43,7,'venta',-2,17,NULL,'2026-08-18 09:51:49'),
(14,NULL,44,7,'venta',-1,1001,NULL,'2026-08-19 17:20:26'),
(7,NULL,45,7,'venta',-1,12,NULL,'2026-08-19 23:09:40'),
(31,NULL,46,5,'venta',-1,999,NULL,'2026-08-20 02:02:58'),
(4,NULL,47,8,'venta',-1,1001,NULL,'2026-08-21 01:27:49'),
(31,NULL,46,1,'cancelacion',1,1000,'Cancelación del pedido','2026-08-21 05:02:58'),
(6,NULL,48,10,'venta',-1,999,NULL,'2026-08-21 17:15:24'),
(6,NULL,48,1,'cancelacion',1,1000,'Cancelación del pedido','2026-08-22 20:15:24'),
(21,NULL,49,5,'venta',-1,1000,NULL,'2026-08-23 03:20:58'),
(24,NULL,49,5,'venta',-2,9,NULL,'2026-08-23 03:20:58'),
(NULL,1,49,5,'venta',-1,995,NULL,'2026-08-23 03:20:58'),
(29,NULL,50,10,'venta',-1,1000,NULL,'2026-08-25 15:04:43'),
(4,NULL,51,10,'venta',-1,1000,NULL,'2026-08-30 04:23:54'),
(34,NULL,51,10,'venta',-1,1000,NULL,'2026-08-30 04:23:54'),
(15,NULL,51,10,'venta',-2,6,NULL,'2026-08-30 04:23:54'),
(39,NULL,52,6,'venta',-1,30,NULL,'2026-08-30 06:05:21'),
(14,NULL,53,3,'venta',-1,1000,NULL,'2026-09-01 00:20:45'),
(5,NULL,54,5,'venta',-1,3,NULL,'2026-09-03 09:53:20'),
(31,NULL,55,5,'venta',-1,999,NULL,'2026-09-04 10:49:21'),
(32,NULL,55,5,'venta',-1,1001,NULL,'2026-09-04 10:49:21'),
(14,NULL,55,5,'venta',-1,999,NULL,'2026-09-04 10:49:21'),
(21,NULL,56,6,'venta',-1,999,NULL,'2026-09-05 16:45:54'),
(20,NULL,57,5,'venta',-1,999,NULL,'2026-09-06 07:46:05'),
(26,NULL,58,7,'venta',-1,3,NULL,'2026-09-08 22:10:00'),
(28,NULL,58,7,'venta',-2,7,NULL,'2026-09-08 22:10:00'),
(29,NULL,58,7,'venta',-1,999,NULL,'2026-09-08 22:10:00'),
(26,NULL,59,4,'venta',-1,2,NULL,'2026-09-10 17:44:20'),
(32,NULL,60,8,'venta',-1,1000,NULL,'2026-09-10 23:01:11'),
(10,NULL,60,8,'venta',-1,1000,NULL,'2026-09-10 23:01:11'),
(8,NULL,61,4,'venta',-1,999,NULL,'2026-09-11 15:46:14'),
(NULL,3,61,4,'venta',-1,998,NULL,'2026-09-11 15:46:14'),
(36,NULL,62,6,'venta',-1,999,NULL,'2026-09-13 08:12:02'),
(35,NULL,63,5,'venta',-2,11,NULL,'2026-09-16 01:05:35'),
(1,NULL,64,6,'venta',-1,12,NULL,'2026-09-16 23:48:02'),
(7,NULL,64,6,'venta',-2,10,NULL,'2026-09-16 23:48:02'),
(40,NULL,65,5,'venta',-1,999,NULL,'2026-09-19 00:25:57'),
(17,NULL,65,5,'venta',-1,26,NULL,'2026-09-19 00:25:57'),
(27,NULL,66,6,'venta',-1,1001,NULL,'2026-09-19 00:47:11'),
(18,NULL,66,6,'venta',-1,999,NULL,'2026-09-19 00:47:11'),
(3,NULL,67,10,'venta',-1,20,NULL,'2026-09-20 03:30:25'),
(17,NULL,68,7,'venta',-1,25,NULL,'2026-09-20 23:21:42'),
(33,NULL,69,5,'venta',-1,7,NULL,'2026-09-21 04:05:02'),
(27,NULL,70,3,'venta',-1,1000,NULL,'2026-09-24 01:01:02'),
(13,NULL,71,8,'venta',-1,4,NULL,'2026-09-24 01:03:51'),
(37,NULL,71,8,'venta',-1,50,NULL,'2026-09-24 01:03:51'),
(33,NULL,71,8,'venta',-1,6,NULL,'2026-09-24 01:03:51'),
(2,NULL,72,7,'venta',-1,999,NULL,'2026-09-25 06:11:00'),
(33,NULL,72,7,'venta',-1,5,NULL,'2026-09-25 06:11:00'),
(22,NULL,72,7,'venta',-1,12,NULL,'2026-09-25 06:11:00'),
(16,NULL,73,10,'venta',-1,999,NULL,'2026-09-25 16:31:37'),
(34,NULL,73,10,'venta',-1,999,NULL,'2026-09-25 16:31:37'),
(12,NULL,73,10,'venta',-1,1000,NULL,'2026-09-25 16:31:37'),
(7,NULL,74,4,'venta',-2,8,NULL,'2026-09-26 01:29:49'),
(32,NULL,74,4,'venta',-1,999,NULL,'2026-09-26 01:29:49'),
(NULL,1,74,4,'venta',-1,994,NULL,'2026-09-26 01:29:49'),
(11,NULL,75,10,'venta',-1,16,NULL,'2026-09-26 09:07:01'),
(11,NULL,76,10,'venta',-1,15,NULL,'2026-09-26 14:41:48'),
(4,NULL,76,10,'venta',-1,999,NULL,'2026-09-26 14:41:48'),
(10,NULL,76,10,'venta',-1,999,NULL,'2026-09-26 14:41:48'),
(6,NULL,77,3,'venta',-1,999,NULL,'2026-09-27 03:28:19'),
(22,NULL,77,3,'venta',-2,10,NULL,'2026-09-27 03:28:19'),
(30,NULL,77,3,'venta',-1,14,NULL,'2026-09-27 03:28:19'),
(12,NULL,78,9,'venta',-1,999,NULL,'2026-09-27 22:41:58'),
(27,NULL,78,9,'venta',-1,999,NULL,'2026-09-27 22:41:58');

INSERT INTO puntos_movimientos (usuario_id, pedido_id, puntos, concepto, creado) VALUES
(6,1,152,'Compra del pedido MF-2026-000001','2026-07-02 01:45:28'),
(6,2,39,'Compra del pedido MF-2026-000002','2026-07-02 07:09:49'),
(7,3,93,'Compra del pedido MF-2026-000003','2026-07-04 02:19:12'),
(5,4,39,'Compra del pedido MF-2026-000004','2026-07-05 00:35:15'),
(10,5,140,'Compra del pedido MF-2026-000005','2026-07-05 05:35:56'),
(3,6,59,'Compra del pedido MF-2026-000006','2026-07-06 17:23:46'),
(5,7,-39,'Descuento en el pedido MF-2026-000007','2026-07-11 21:40:40'),
(5,7,68,'Compra del pedido MF-2026-000007','2026-07-11 21:40:40'),
(5,8,29,'Compra del pedido MF-2026-000008','2026-07-12 01:17:33'),
(10,9,79,'Compra del pedido MF-2026-000009','2026-07-12 04:38:14'),
(8,10,132,'Compra del pedido MF-2026-000010','2026-07-14 06:51:06'),
(9,11,29,'Compra del pedido MF-2026-000011','2026-07-15 08:55:35'),
(7,12,69,'Compra del pedido MF-2026-000012','2026-07-17 08:47:02'),
(10,13,128,'Compra del pedido MF-2026-000013','2026-07-18 10:44:57'),
(7,14,-162,'Descuento en el pedido MF-2026-000014','2026-07-20 05:58:37'),
(7,14,88,'Compra del pedido MF-2026-000014','2026-07-20 05:58:37'),
(3,15,49,'Compra del pedido MF-2026-000015','2026-07-20 23:12:20'),
(4,16,44,'Compra del pedido MF-2026-000016','2026-07-22 20:29:41'),
(4,17,-44,'Descuento en el pedido MF-2026-000017','2026-07-23 19:02:44'),
(4,17,29,'Compra del pedido MF-2026-000017','2026-07-23 19:02:44'),
(3,18,142,'Compra del pedido MF-2026-000018','2026-07-24 21:20:52'),
(5,19,49,'Compra del pedido MF-2026-000019','2026-07-24 23:18:27'),
(6,20,39,'Compra del pedido MF-2026-000020','2026-07-30 11:02:43'),
(5,21,137,'Compra del pedido MF-2026-000021','2026-07-31 08:59:32'),
(5,22,-283,'Descuento en el pedido MF-2026-000022','2026-08-01 21:09:53'),
(5,22,137,'Compra del pedido MF-2026-000022','2026-08-01 21:09:53'),
(3,23,-250,'Descuento en el pedido MF-2026-000023','2026-08-03 11:23:54'),
(3,23,34,'Compra del pedido MF-2026-000023','2026-08-03 11:23:54'),
(9,24,-29,'Descuento en el pedido MF-2026-000024','2026-08-03 18:13:19'),
(9,24,108,'Compra del pedido MF-2026-000024','2026-08-03 18:13:19'),
(6,25,122,'Compra del pedido MF-2026-000025','2026-08-03 19:09:33'),
(7,26,44,'Compra del pedido MF-2026-000026','2026-08-03 21:50:03'),
(3,27,152,'Compra del pedido MF-2026-000027','2026-08-04 01:02:22'),
(3,28,44,'Compra del pedido MF-2026-000028','2026-08-04 02:24:40'),
(8,29,-132,'Descuento en el pedido MF-2026-000029','2026-08-05 04:08:52'),
(8,29,39,'Compra del pedido MF-2026-000029','2026-08-05 04:08:52'),
(3,30,-230,'Descuento en el pedido MF-2026-000030','2026-08-10 01:06:37'),
(3,30,29,'Compra del pedido MF-2026-000030','2026-08-10 01:06:37'),
(9,31,-108,'Descuento en el pedido MF-2026-000031','2026-08-10 05:39:41'),
(9,31,88,'Compra del pedido MF-2026-000031','2026-08-10 05:39:41'),
(7,32,29,'Compra del pedido MF-2026-000032','2026-08-10 09:50:06'),
(9,33,69,'Compra del pedido MF-2026-000033','2026-08-10 20:50:20'),
(4,34,-29,'Descuento en el pedido MF-2026-000034','2026-08-12 03:12:03'),
(4,34,44,'Compra del pedido MF-2026-000034','2026-08-12 03:12:03'),
(3,35,113,'Compra del pedido MF-2026-000035','2026-08-12 10:28:28'),
(6,36,128,'Compra del pedido MF-2026-000036','2026-08-12 23:59:28'),
(6,36,-128,'Cancelación del pedido MF-2026-000036','2026-08-14 02:59:28'),
(6,37,78,'Compra del pedido MF-2026-000037','2026-08-13 05:43:09'),
(8,38,34,'Compra del pedido MF-2026-000038','2026-08-13 22:48:19'),
(7,39,49,'Compra del pedido MF-2026-000039','2026-08-14 01:26:06'),
(7,39,-49,'Cancelación del pedido MF-2026-000039','2026-08-15 04:26:06'),
(8,40,44,'Compra del pedido MF-2026-000040','2026-08-15 14:33:56'),
(7,41,117,'Compra del pedido MF-2026-000041','2026-08-15 20:19:29'),
(10,42,-347,'Descuento en el pedido MF-2026-000042','2026-08-17 11:37:54'),
(10,42,137,'Compra del pedido MF-2026-000042','2026-08-17 11:37:54'),
(7,43,-278,'Descuento en el pedido MF-2026-000043','2026-08-18 09:51:49'),
(7,43,68,'Compra del pedido MF-2026-000043','2026-08-18 09:51:49'),
(7,44,49,'Compra del pedido MF-2026-000044','2026-08-19 17:20:26'),
(7,45,-117,'Descuento en el pedido MF-2026-000045','2026-08-19 23:09:40'),
(7,45,79,'Compra del pedido MF-2026-000045','2026-08-19 23:09:40'),
(5,46,49,'Compra del pedido MF-2026-000046','2026-08-20 02:02:58'),
(5,46,-49,'Cancelación del pedido MF-2026-000046','2026-08-21 05:02:58'),
(8,47,39,'Compra del pedido MF-2026-000047','2026-08-21 01:27:49'),
(10,48,44,'Compra del pedido MF-2026-000048','2026-08-21 17:15:24'),
(10,48,-44,'Cancelación del pedido MF-2026-000048','2026-08-22 20:15:24'),
(5,49,147,'Compra del pedido MF-2026-000049','2026-08-23 03:20:58'),
(10,50,-137,'Descuento en el pedido MF-2026-000050','2026-08-25 15:04:43'),
(10,50,49,'Compra del pedido MF-2026-000050','2026-08-25 15:04:43'),
(10,51,-49,'Descuento en el pedido MF-2026-000051','2026-08-30 04:23:54'),
(10,51,156,'Compra del pedido MF-2026-000051','2026-08-30 04:23:54'),
(6,52,-430,'Descuento en el pedido MF-2026-000052','2026-08-30 06:05:21'),
(6,52,69,'Compra del pedido MF-2026-000052','2026-08-30 06:05:21'),
(3,53,49,'Compra del pedido MF-2026-000053','2026-09-01 00:20:45'),
(5,54,44,'Compra del pedido MF-2026-000054','2026-09-03 09:53:20'),
(5,55,137,'Compra del pedido MF-2026-000055','2026-09-04 10:49:21'),
(6,56,69,'Compra del pedido MF-2026-000056','2026-09-05 16:45:54'),
(5,57,-465,'Descuento en el pedido MF-2026-000057','2026-09-06 07:46:05'),
(5,57,69,'Compra del pedido MF-2026-000057','2026-09-06 07:46:05'),
(7,58,206,'Compra del pedido MF-2026-000058','2026-09-08 22:10:00'),
(4,59,59,'Compra del pedido MF-2026-000059','2026-09-10 17:44:20'),
(8,60,-156,'Descuento en el pedido MF-2026-000060','2026-09-10 23:01:11'),
(8,60,98,'Compra del pedido MF-2026-000060','2026-09-10 23:01:11'),
(4,61,-103,'Descuento en el pedido MF-2026-000061','2026-09-11 15:46:14'),
(4,61,79,'Compra del pedido MF-2026-000061','2026-09-11 15:46:14'),
(6,62,34,'Compra del pedido MF-2026-000062','2026-09-13 08:12:02'),
(5,63,68,'Compra del pedido MF-2026-000063','2026-09-16 01:05:35'),
(6,64,237,'Compra del pedido MF-2026-000064','2026-09-16 23:48:02'),
(5,65,113,'Compra del pedido MF-2026-000065','2026-09-19 00:25:57'),
(6,66,81,'Compra del pedido MF-2026-000066','2026-09-19 00:47:11'),
(10,67,39,'Compra del pedido MF-2026-000067','2026-09-20 03:30:25'),
(7,68,-285,'Descuento en el pedido MF-2026-000068','2026-09-20 23:21:42'),
(7,68,44,'Compra del pedido MF-2026-000068','2026-09-20 23:21:42'),
(5,69,-250,'Descuento en el pedido MF-2026-000069','2026-09-21 04:05:02'),
(5,69,29,'Compra del pedido MF-2026-000069','2026-09-21 04:05:02'),
(3,70,-191,'Descuento en el pedido MF-2026-000070','2026-09-24 01:01:02'),
(3,70,59,'Compra del pedido MF-2026-000070','2026-09-24 01:01:02'),
(8,71,162,'Compra del pedido MF-2026-000071','2026-09-24 01:03:51'),
(7,72,152,'Compra del pedido MF-2026-000072','2026-09-25 06:11:00'),
(10,73,107,'Compra del pedido MF-2026-000073','2026-09-25 16:31:37'),
(4,74,-79,'Descuento en el pedido MF-2026-000074','2026-09-26 01:29:49'),
(4,74,197,'Compra del pedido MF-2026-000074','2026-09-26 01:29:49'),
(10,75,-302,'Descuento en el pedido MF-2026-000075','2026-09-26 09:07:01'),
(10,75,34,'Compra del pedido MF-2026-000075','2026-09-26 09:07:01'),
(10,76,132,'Compra del pedido MF-2026-000076','2026-09-26 14:41:48'),
(3,77,181,'Compra del pedido MF-2026-000077','2026-09-27 03:28:19'),
(9,78,-157,'Descuento en el pedido MF-2026-000078','2026-09-27 22:41:58'),
(9,78,93,'Compra del pedido MF-2026-000078','2026-09-27 22:41:58');

INSERT INTO historial (usuario_id, accion, entidad, entidad_id, antes, despues, creado) VALUES
(6,'crear','pedido',1,NULL,'{"folio": "MF-2026-000001", "total": 3097.0, "estado": "pagado"}','2026-07-02 01:45:28'),
(6,'crear','pedido',2,NULL,'{"folio": "MF-2026-000002", "total": 799.0, "estado": "pagado"}','2026-07-02 07:09:49'),
(7,'crear','pedido',3,NULL,'{"folio": "MF-2026-000003", "total": 1898.0, "estado": "pagado"}','2026-07-04 02:19:12'),
(5,'crear','pedido',4,NULL,'{"folio": "MF-2026-000004", "total": 799.0, "estado": "pagado"}','2026-07-05 00:35:15'),
(10,'crear','pedido',5,NULL,'{"folio": "MF-2026-000005", "total": 2847.0, "estado": "pagado"}','2026-07-05 05:35:56'),
(3,'crear','pedido',6,NULL,'{"folio": "MF-2026-000006", "total": 1399.0, "estado": "pagado"}','2026-07-06 17:23:46'),
(5,'crear','pedido',7,NULL,'{"folio": "MF-2026-000007", "total": 1359.0, "estado": "pagado"}','2026-07-11 21:40:40'),
(5,'crear','pedido',8,NULL,'{"folio": "MF-2026-000008", "total": 599.0, "estado": "pagado"}','2026-07-12 01:17:33'),
(10,'crear','pedido',9,NULL,'{"folio": "MF-2026-000009", "total": 1599.0, "estado": "pagado"}','2026-07-12 04:38:14'),
(8,'crear','pedido',10,NULL,'{"folio": "MF-2026-000010", "total": 2697.0, "estado": "pagado"}','2026-07-14 06:51:06'),
(9,'crear','pedido',11,NULL,'{"folio": "MF-2026-000011", "total": 599.0, "estado": "pagado"}','2026-07-15 08:55:35'),
(7,'crear','pedido',12,NULL,'{"folio": "MF-2026-000012", "total": 1599.0, "estado": "pagado"}','2026-07-17 08:47:02'),
(10,'crear','pedido',13,NULL,'{"folio": "MF-2026-000013", "total": 2598.0, "estado": "pagado"}','2026-07-18 10:44:57'),
(7,'crear','pedido',14,NULL,'{"folio": "MF-2026-000014", "total": 1636.0, "estado": "pagado"}','2026-07-20 05:58:37'),
(3,'crear','pedido',15,NULL,'{"folio": "MF-2026-000015", "total": 999.0, "estado": "pagado"}','2026-07-20 23:12:20'),
(4,'crear','pedido',16,NULL,'{"folio": "MF-2026-000016", "total": 899.0, "estado": "pagado"}','2026-07-22 20:29:41'),
(4,'crear','pedido',17,NULL,'{"folio": "MF-2026-000017", "total": 555.0, "estado": "pagado"}','2026-07-23 19:02:44'),
(3,'crear','pedido',18,NULL,'{"folio": "MF-2026-000018", "total": 2897.0, "estado": "pagado"}','2026-07-24 21:20:52'),
(5,'crear','pedido',19,NULL,'{"folio": "MF-2026-000019", "total": 999.0, "estado": "pagado"}','2026-07-24 23:18:27'),
(6,'crear','pedido',20,NULL,'{"folio": "MF-2026-000020", "total": 799.0, "estado": "pagado"}','2026-07-30 11:02:43'),
(5,'crear','pedido',21,NULL,'{"folio": "MF-2026-000021", "total": 2797.0, "estado": "pagado"}','2026-07-31 08:59:32'),
(5,'crear','pedido',22,NULL,'{"folio": "MF-2026-000022", "total": 3514.0, "estado": "pagado"}','2026-08-01 21:09:53'),
(3,'crear','pedido',23,NULL,'{"folio": "MF-2026-000023", "total": 449.0, "estado": "pagado"}','2026-08-03 11:23:54'),
(9,'crear','pedido',24,NULL,'{"folio": "MF-2026-000024", "total": 2469.0, "estado": "pagado"}','2026-08-03 18:13:19'),
(6,'crear','pedido',25,NULL,'{"folio": "MF-2026-000025", "total": 2497.0, "estado": "pagado"}','2026-08-03 19:09:33'),
(7,'crear','pedido',26,NULL,'{"folio": "MF-2026-000026", "total": 899.0, "estado": "pagado"}','2026-08-03 21:50:03'),
(3,'crear','pedido',27,NULL,'{"folio": "MF-2026-000027", "total": 4097.0, "estado": "pagado"}','2026-08-04 01:02:22'),
(3,'crear','pedido',28,NULL,'{"folio": "MF-2026-000028", "total": 899.0, "estado": "pagado"}','2026-08-04 02:24:40'),
(8,'crear','pedido',29,NULL,'{"folio": "MF-2026-000029", "total": 667.0, "estado": "pagado"}','2026-08-05 04:08:52'),
(3,'crear','pedido',30,NULL,'{"folio": "MF-2026-000030", "total": 369.0, "estado": "pagado"}','2026-08-10 01:06:37'),
(9,'crear','pedido',31,NULL,'{"folio": "MF-2026-000031", "total": 1690.0, "estado": "pagado"}','2026-08-10 05:39:41'),
(7,'crear','pedido',32,NULL,'{"folio": "MF-2026-000032", "total": 599.0, "estado": "pagado"}','2026-08-10 09:50:06'),
(9,'crear','pedido',33,NULL,'{"folio": "MF-2026-000033", "total": 1399.0, "estado": "pagado"}','2026-08-10 20:50:20'),
(4,'crear','pedido',34,NULL,'{"folio": "MF-2026-000034", "total": 1170.0, "estado": "pagado"}','2026-08-12 03:12:03'),
(3,'crear','pedido',35,NULL,'{"folio": "MF-2026-000035", "total": 2598.0, "estado": "pagado"}','2026-08-12 10:28:28'),
(6,'crear','pedido',36,NULL,'{"folio": "MF-2026-000036", "total": 2598.0, "estado": "pagado"}','2026-08-12 23:59:28'),
(1,'cancelar','pedido',36,'{"estado": "pagado"}','{"estado": "cancelado", "motivo": "Cancelado a petición del cliente"}','2026-08-14 02:59:28'),
(6,'crear','pedido',37,NULL,'{"folio": "MF-2026-000037", "total": 1798.0, "estado": "pagado"}','2026-08-13 05:43:09'),
(8,'crear','pedido',38,NULL,'{"folio": "MF-2026-000038", "total": 699.0, "estado": "pagado"}','2026-08-13 22:48:19'),
(7,'crear','pedido',39,NULL,'{"folio": "MF-2026-000039", "total": 999.0, "estado": "pagado"}','2026-08-14 01:26:06'),
(1,'cancelar','pedido',39,'{"estado": "pagado"}','{"estado": "cancelado", "motivo": "Cancelado a petición del cliente"}','2026-08-15 04:26:06'),
(8,'crear','pedido',40,NULL,'{"folio": "MF-2026-000040", "total": 899.0, "estado": "pagado"}','2026-08-15 14:33:56'),
(7,'crear','pedido',41,NULL,'{"folio": "MF-2026-000041", "total": 2397.0, "estado": "pagado"}','2026-08-15 20:19:29'),
(10,'crear','pedido',42,NULL,'{"folio": "MF-2026-000042", "total": 2450.0, "estado": "pagado"}','2026-08-17 11:37:54'),
(7,'crear','pedido',43,NULL,'{"folio": "MF-2026-000043", "total": 1120.0, "estado": "pagado"}','2026-08-18 09:51:49'),
(7,'crear','pedido',44,NULL,'{"folio": "MF-2026-000044", "total": 999.0, "estado": "pagado"}','2026-08-19 17:20:26'),
(7,'crear','pedido',45,NULL,'{"folio": "MF-2026-000045", "total": 1482.0, "estado": "pagado"}','2026-08-19 23:09:40'),
(5,'crear','pedido',46,NULL,'{"folio": "MF-2026-000046", "total": 999.0, "estado": "pagado"}','2026-08-20 02:02:58'),
(1,'cancelar','pedido',46,'{"estado": "pagado"}','{"estado": "cancelado", "motivo": "Cancelado a petición del cliente"}','2026-08-21 05:02:58'),
(8,'crear','pedido',47,NULL,'{"folio": "MF-2026-000047", "total": 799.0, "estado": "pagado"}','2026-08-21 01:27:49'),
(10,'crear','pedido',48,NULL,'{"folio": "MF-2026-000048", "total": 899.0, "estado": "pagado"}','2026-08-21 17:15:24'),
(1,'cancelar','pedido',48,'{"estado": "pagado"}','{"estado": "cancelado", "motivo": "Cancelado a petición del cliente"}','2026-08-22 20:15:24'),
(5,'crear','pedido',49,NULL,'{"folio": "MF-2026-000049", "total": 3197.0, "estado": "pagado"}','2026-08-23 03:20:58'),
(10,'crear','pedido',50,NULL,'{"folio": "MF-2026-000050", "total": 862.0, "estado": "pagado"}','2026-08-25 15:04:43'),
(10,'crear','pedido',51,NULL,'{"folio": "MF-2026-000051", "total": 3147.0, "estado": "pagado"}','2026-08-30 04:23:54'),
(6,'crear','pedido',52,NULL,'{"folio": "MF-2026-000052", "total": 969.0, "estado": "pagado"}','2026-08-30 06:05:21'),
(3,'crear','pedido',53,NULL,'{"folio": "MF-2026-000053", "total": 999.0, "estado": "pagado"}','2026-09-01 00:20:45'),
(5,'crear','pedido',54,NULL,'{"folio": "MF-2026-000054", "total": 899.0, "estado": "pagado"}','2026-09-03 09:53:20'),
(5,'crear','pedido',55,NULL,'{"folio": "MF-2026-000055", "total": 2797.0, "estado": "pagado"}','2026-09-04 10:49:21'),
(6,'crear','pedido',56,NULL,'{"folio": "MF-2026-000056", "total": 1399.0, "estado": "pagado"}','2026-09-05 16:45:54'),
(5,'crear','pedido',57,NULL,'{"folio": "MF-2026-000057", "total": 934.0, "estado": "pagado"}','2026-09-06 07:46:05'),
(7,'crear','pedido',58,NULL,'{"folio": "MF-2026-000058", "total": 4196.0, "estado": "pagado"}','2026-09-08 22:10:00'),
(4,'crear','pedido',59,NULL,'{"folio": "MF-2026-000059", "total": 1199.0, "estado": "pagado"}','2026-09-10 17:44:20'),
(8,'crear','pedido',60,NULL,'{"folio": "MF-2026-000060", "total": 1842.0, "estado": "pagado"}','2026-09-10 23:01:11'),
(4,'crear','pedido',61,NULL,'{"folio": "MF-2026-000061", "total": 1996.0, "estado": "pagado"}','2026-09-11 15:46:14'),
(6,'crear','pedido',62,NULL,'{"folio": "MF-2026-000062", "total": 699.0, "estado": "pagado"}','2026-09-13 08:12:02'),
(5,'crear','pedido',63,NULL,'{"folio": "MF-2026-000063", "total": 1398.0, "estado": "pagado"}','2026-09-16 01:05:35'),
(6,'crear','pedido',64,NULL,'{"folio": "MF-2026-000064", "total": 4797.0, "estado": "pagado"}','2026-09-16 23:48:02'),
(5,'crear','pedido',65,NULL,'{"folio": "MF-2026-000065", "total": 2298.0, "estado": "pagado"}','2026-09-19 00:25:57'),
(6,'crear','pedido',66,NULL,'{"folio": "MF-2026-000066", "total": 1648.0, "estado": "pagado"}','2026-09-19 00:47:11'),
(10,'crear','pedido',67,NULL,'{"folio": "MF-2026-000067", "total": 799.0, "estado": "pagado"}','2026-09-20 03:30:25'),
(7,'crear','pedido',68,NULL,'{"folio": "MF-2026-000068", "total": 614.0, "estado": "pagado"}','2026-09-20 23:21:42'),
(5,'crear','pedido',69,NULL,'{"folio": "MF-2026-000069", "total": 349.0, "estado": "pagado"}','2026-09-21 04:05:02'),
(3,'crear','pedido',70,NULL,'{"folio": "MF-2026-000070", "total": 1008.0, "estado": "pagado"}','2026-09-24 01:01:02'),
(8,'crear','pedido',71,NULL,'{"folio": "MF-2026-000071", "total": 3297.0, "estado": "pagado"}','2026-09-24 01:03:51'),
(7,'crear','pedido',72,NULL,'{"folio": "MF-2026-000072", "total": 3097.0, "estado": "pagado"}','2026-09-25 06:11:00'),
(10,'crear','pedido',73,NULL,'{"folio": "MF-2026-000073", "total": 2197.0, "estado": "pagado"}','2026-09-25 16:31:37'),
(4,'crear','pedido',74,NULL,'{"folio": "MF-2026-000074", "total": 4118.0, "estado": "pagado"}','2026-09-26 01:29:49'),
(10,'crear','pedido',75,NULL,'{"folio": "MF-2026-000075", "total": 397.0, "estado": "pagado"}','2026-09-26 09:07:01'),
(10,'crear','pedido',76,NULL,'{"folio": "MF-2026-000076", "total": 2697.0, "estado": "pagado"}','2026-09-26 14:41:48'),
(3,'crear','pedido',77,NULL,'{"folio": "MF-2026-000077", "total": 3696.0, "estado": "pagado"}','2026-09-27 03:28:19'),
(9,'crear','pedido',78,NULL,'{"folio": "MF-2026-000078", "total": 1741.0, "estado": "pagado"}','2026-09-27 22:41:58');

-- Existencias de tarjetas PSN después de las ventas
UPDATE tarjetas_psn SET stock = 994 WHERE id = 1;
UPDATE tarjetas_psn SET stock = 996 WHERE id = 2;
UPDATE tarjetas_psn SET stock = 998 WHERE id = 3;
UPDATE tarjetas_psn SET stock = 997 WHERE id = 4;

-- Saldo de puntos de cada cliente según sus movimientos
UPDATE usuarios SET puntos = 240 WHERE id = 3;
UPDATE usuarios SET puntos = 197 WHERE id = 4;
UPDATE usuarios SET puntos = 29 WHERE id = 5;
UPDATE usuarios SET puntos = 490 WHERE id = 6;
UPDATE usuarios SET puntos = 196 WHERE id = 7;
UPDATE usuarios SET puntos = 260 WHERE id = 8;
UPDATE usuarios SET puntos = 93 WHERE id = 9;
UPDATE usuarios SET puntos = 166 WHERE id = 10;

-- La calificación de cada juego sale de sus reseñas reales
UPDATE juegos j SET calificacion = COALESCE((SELECT ROUND(AVG(r.calificacion), 1) FROM resenas r WHERE r.juego_id = j.id), 0),
                   total_resenas = (SELECT COUNT(*) FROM resenas r WHERE r.juego_id = j.id);

-- Fechas al día: las ventas de ejemplo se recorren para que la última sea de ayer.
-- Así el dashboard (ventas del mes y de los últimos 30 días) siempre tiene datos sin importar cuándo se importe.
SET @dias = GREATEST(0, DATEDIFF(CURDATE(), (SELECT MAX(DATE(creado)) FROM pedidos)) - 1);
UPDATE pedidos SET creado = creado + INTERVAL @dias DAY, fecha_cancelacion = fecha_cancelacion + INTERVAL @dias DAY;
UPDATE codigos_digitales SET creado = creado + INTERVAL @dias DAY;
UPDATE puntos_movimientos SET creado = creado + INTERVAL @dias DAY;
UPDATE movimientos_inventario SET creado = creado + INTERVAL @dias DAY;
UPDATE historial SET creado = creado + INTERVAL @dias DAY;
UPDATE resenas SET creado = creado + INTERVAL @dias DAY;
UPDATE resenas_tienda SET creado = creado + INTERVAL @dias DAY;
UPDATE wishlist SET creado = creado + INTERVAL @dias DAY;
UPDATE usuarios SET creado = creado + INTERVAL @dias DAY;

-- Tráileres de YouTube (también en database/trailers.sql para bases ya cargadas)
UPDATE juegos SET trailer_youtube = '3Z42tBfBLJY' WHERE slug = 'marvels-wolverine';
UPDATE juegos SET trailer_youtube = '9fVYKsEmuRo' WHERE slug = 'marvels-spider-man-2';
UPDATE juegos SET trailer_youtube = 'OoeMFI3TQM0' WHERE slug = 'god-of-war-ragnarok';
UPDATE juegos SET trailer_youtube = 'sLcksHR30UA' WHERE slug = 'ghost-of-yotei';
UPDATE juegos SET trailer_youtube = 'wHMNQzLG_Jg' WHERE slug = 'astro-bot';
UPDATE juegos SET trailer_youtube = 'UxDWGW7Z67I' WHERE slug = 'horizon-forbidden-west';
UPDATE juegos SET trailer_youtube = 'AKXiKBnzpBQ' WHERE slug = 'elden-ring';
UPDATE juegos SET trailer_youtube = 'Q56cRDseTGQ' WHERE slug = 'final-fantasy-vii-rebirth';
UPDATE juegos SET trailer_youtube = 'P54idPyazqw' WHERE slug = 'hogwarts-legacy';
UPDATE juegos SET trailer_youtube = 'qHLKlKFPn-U' WHERE slug = 'ea-sports-fc-26';
UPDATE juegos SET trailer_youtube = 'lrN5qfrygAA' WHERE slug = 'nba-2k26';
UPDATE juegos SET trailer_youtube = '1tBUsXIkG1A' WHERE slug = 'gran-turismo-7';
UPDATE juegos SET trailer_youtube = 'j5Ic2z3_xp0' WHERE slug = 'resident-evil-4';
UPDATE juegos SET trailer_youtube = '7f5qac5f3mE' WHERE slug = 'silent-hill-2';
UPDATE juegos SET trailer_youtube = 'R2Ebc_OFeug' WHERE slug = 'the-last-of-us-part-i';
UPDATE juegos SET trailer_youtube = 'LrBzuHF0sHs' WHERE slug = 'call-of-duty-black-ops-6';
UPDATE juegos SET trailer_youtube = 'wPU4amA6RYk' WHERE slug = 'helldivers-2';
UPDATE juegos SET trailer_youtube = 'MYa7L4jp11E' WHERE slug = 'mortal-kombat-1';
UPDATE juegos SET trailer_youtube = '3bJSZL4e_TI' WHERE slug = 'ratchet-and-clank-una-dimension-aparte';
UPDATE juegos SET trailer_youtube = 'QdBZY2fkU-0' WHERE slug = 'grand-theft-auto-vi';
UPDATE juegos SET trailer_youtube = 'qrh3KVLxdV4' WHERE slug = 'phantom-blade-zero';
