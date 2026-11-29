-- NutriVida - script completo de base de datos (MySQL 8 / MariaDB de XAMPP)
-- Crea la base nutrivida_db con sus tablas y datos iniciales.
-- Es la union de las migraciones Flyway V1 a V4 (src/main/resources/db/migration).
-- No es obligatorio: si la base no existe, el backend la crea sola al arrancar.
-- Usuarios de prueba: admin@duoc.cl / admin123 (ADMIN) y cliente@gmail.com / cliente123 (CLIENTE).

SET NAMES utf8mb4;
DROP DATABASE IF EXISTS nutrivida_db;
CREATE DATABASE nutrivida_db CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE nutrivida_db;

-- ============================================================
-- V1__crear_tablas.sql
-- ============================================================

-- NutriVida - esquema inicial (MySQL 8)
-- Los largos y rangos replican las validaciones de src/utils/validaciones.js

CREATE TABLE productos (
                           id BIGINT NOT NULL AUTO_INCREMENT,
                           codigo VARCHAR(60) NOT NULL,                 -- slug usado en /producto?id=...
                           nombre VARCHAR(60) NOT NULL,                 -- 3 a 60 caracteres
                           tipo VARCHAR(10) NOT NULL,                   -- 'Producto' o 'Servicio'
                           precio INT NOT NULL,                         -- CLP entero, 1 a 9999999
                           unidad VARCHAR(30) NOT NULL,                 -- envase, pack, plan, sesion...
                           resumen VARCHAR(120) NOT NULL,               -- 10 a 120 caracteres
                           descripcion TEXT NOT NULL,
                           PRIMARY KEY (id),
                           UNIQUE KEY uk_productos_codigo (codigo),
                           CONSTRAINT ck_productos_tipo CHECK (tipo IN ('Producto', 'Servicio')),
                           CONSTRAINT ck_productos_precio CHECK (precio BETWEEN 1 AND 9999999)
);

CREATE TABLE producto_imagenes (
                                   id BIGINT NOT NULL AUTO_INCREMENT,
                                   producto_id BIGINT NOT NULL,
                                   archivo VARCHAR(150) NOT NULL,
                                   texto VARCHAR(150) NOT NULL,                 -- texto alternativo
                                   orden INT NOT NULL,
                                   PRIMARY KEY (id),
                                   UNIQUE KEY uk_imagen_orden (producto_id, orden),
                                   CONSTRAINT fk_imagenes_producto FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE CASCADE
);

CREATE TABLE producto_beneficios (
                                     id BIGINT NOT NULL AUTO_INCREMENT,
                                     producto_id BIGINT NOT NULL,
                                     texto VARCHAR(200) NOT NULL,
                                     orden INT NOT NULL,
                                     PRIMARY KEY (id),
                                     UNIQUE KEY uk_beneficio_orden (producto_id, orden),
                                     CONSTRAINT fk_beneficios_producto FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE CASCADE
);

CREATE TABLE producto_ficha (
                                id BIGINT NOT NULL AUTO_INCREMENT,
                                producto_id BIGINT NOT NULL,
                                etiqueta VARCHAR(60) NOT NULL,
                                valor VARCHAR(150) NOT NULL,
                                orden INT NOT NULL,
                                PRIMARY KEY (id),
                                UNIQUE KEY uk_ficha_orden (producto_id, orden),
                                CONSTRAINT fk_ficha_producto FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE CASCADE
);

CREATE TABLE regiones (
                          id INT NOT NULL AUTO_INCREMENT,
                          nombre VARCHAR(50) NOT NULL,
                          PRIMARY KEY (id),
                          UNIQUE KEY uk_regiones_nombre (nombre)
);

CREATE TABLE comunas (
                         id INT NOT NULL AUTO_INCREMENT,
                         region_id INT NOT NULL,
                         nombre VARCHAR(50) NOT NULL,
                         PRIMARY KEY (id),
                         UNIQUE KEY uk_comunas_region_nombre (region_id, nombre),
                         CONSTRAINT fk_comunas_region FOREIGN KEY (region_id) REFERENCES regiones (id)
);

CREATE TABLE usuarios (
                          id BIGINT NOT NULL AUTO_INCREMENT,
                          run VARCHAR(9) NOT NULL,                     -- sin puntos ni guion, 7 a 9 caracteres
                          nombre VARCHAR(50) NOT NULL,
                          apellidos VARCHAR(100) NOT NULL,
                          correo VARCHAR(100) NOT NULL,                -- @duoc.cl, @profesor.duoc.cl o @gmail.com
                          contrasena VARCHAR(10) NOT NULL,             -- 4 a 10 caracteres
                          fecha_nacimiento DATE,                       -- opcional en el registro
                          region_id INT NOT NULL,
                          comuna_id INT NOT NULL,
                          objetivo VARCHAR(30) NOT NULL,
                          tipo_alimentacion VARCHAR(15) NOT NULL,
                          restricciones VARCHAR(200),                  -- opcional
                          rol VARCHAR(10) NOT NULL DEFAULT 'CLIENTE',
                          PRIMARY KEY (id),
                          UNIQUE KEY uk_usuarios_run (run),
                          UNIQUE KEY uk_usuarios_correo (correo),
                          CONSTRAINT ck_usuarios_objetivo CHECK (objetivo IN (
                                                                              'Bajar de peso', 'Ganar masa muscular', 'Mantener mi peso', 'Alimentarme más saludable')),
                          CONSTRAINT ck_usuarios_alimentacion CHECK (tipo_alimentacion IN (
                                                                                           'Omnívora', 'Vegetariana', 'Vegana', 'Otra')),
                          CONSTRAINT fk_usuarios_region FOREIGN KEY (region_id) REFERENCES regiones (id),
                          CONSTRAINT fk_usuarios_comuna FOREIGN KEY (comuna_id) REFERENCES comunas (id),
                          CONSTRAINT ck_usuarios_rol CHECK (rol IN ('ADMIN', 'CLIENTE'))
);

CREATE TABLE ventas (
                        id BIGINT NOT NULL AUTO_INCREMENT,
                        fecha DATE NOT NULL,
                        usuario_id BIGINT NOT NULL,
                        total INT NOT NULL,
                        PRIMARY KEY (id),
                        CONSTRAINT fk_ventas_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id),
                        CONSTRAINT ck_ventas_total CHECK (total >= 0)
);

CREATE TABLE venta_detalle (
                               id BIGINT NOT NULL AUTO_INCREMENT,
                               venta_id BIGINT NOT NULL,
                               producto_id BIGINT NOT NULL,
                               cantidad INT NOT NULL,                       -- tope de 20 por compra en linea
                               precio_unitario INT NOT NULL,                -- precio congelado al momento de la venta
                               subtotal INT NOT NULL,
                               PRIMARY KEY (id),
                               UNIQUE KEY uk_detalle_producto (venta_id, producto_id),
                               CONSTRAINT fk_detalle_venta FOREIGN KEY (venta_id) REFERENCES ventas (id) ON DELETE CASCADE,
                               CONSTRAINT fk_detalle_producto FOREIGN KEY (producto_id) REFERENCES productos (id),
                               CONSTRAINT ck_detalle_cantidad CHECK (cantidad BETWEEN 1 AND 20)
);

-- ============================================================
-- V2__datos_iniciales.sql
-- ============================================================

-- NutriVida - datos iniciales tomados de src/data/productos.js y src/data/usuarios.js

INSERT INTO productos (id, codigo, nombre, tipo, precio, unidad, resumen, descripcion) VALUES
                                                                                           (1, 'proteina-vegetal', 'Proteína vegetal 1 kg', 'Producto', 18990, 'envase',
                                                                                            'Mezcla de arveja y arroz integral con 24 g de proteína por porción. Sabor vainilla, sin azúcar añadida.',
                                                                                            'Mezcla de proteína de arveja y arroz integral germinado que aporta 24 g de proteína por porción de 30 g, con perfil completo de aminoácidos. Sabor vainilla natural, sin azúcar añadida ni colorantes. El envase rinde aproximadamente 33 porciones.'),
                                                                                           (2, 'pack-snacks', 'Pack snacks saludables', 'Producto', 12500, 'pack',
                                                                                            '12 unidades surtidas entre barras de cereal, frutos secos y garbanzos tostados para la colación.',
                                                                                            'Doce colaciones listas para llevar: cuatro barras de cereal con quinoa, cuatro bolsitas de frutos secos sin sal y cuatro de garbanzos tostados. Todas bajo 180 calorías por unidad y sin sellos de advertencia.'),
                                                                                           (3, 'multivitaminico', 'Multivitamínico 60 cáps', 'Producto', 9990, 'frasco',
                                                                                            'Complejo de vitaminas A, C, D, E y grupo B más zinc. Dos meses de aporte diario en una toma.',
                                                                                            'Complejo diario con vitaminas A, C, D, E y del grupo B, más zinc y magnesio. Una cápsula al día cubre el 100% de la ingesta diaria recomendada para personas adultas. Cápsula vegetal, sin gluten ni lactosa.'),
                                                                                           (4, 'plan-alimenticio', 'Plan alimenticio descargable', 'Servicio', 7990, 'plan',
                                                                                            'Minuta de 4 semanas en PDF con lista de compras, equivalencias y recetas para el día a día.',
                                                                                            'Minuta de cuatro semanas en formato PDF, preparada por nuestro equipo de nutricionistas. Incluye desayunos, almuerzos, cenas y colaciones, lista de compras semanal, tabla de equivalencias para intercambiar alimentos y 20 recetas explicadas paso a paso.'),
                                                                                           (5, 'consulta-online', 'Consulta nutricional online', 'Servicio', 24990, 'sesión',
                                                                                            '50 minutos por videollamada con una nutricionista colegiada, más un informe escrito con las indicaciones.',
                                                                                            'Sesión de 50 minutos por videollamada con una nutricionista colegiada. Revisamos tus hábitos, antecedentes de salud y objetivos, y al terminar recibes un informe escrito con las indicaciones acordadas y una minuta base para la primera semana.'),
                                                                                           (6, 'pack-sesiones', 'Pack 4 sesiones de control', 'Servicio', 79990, 'pack',
                                                                                            'Acompañamiento de tres meses: cuatro controles quincenales con ajustes del plan según tus avances.',
                                                                                            'Acompañamiento de tres meses con cuatro controles quincenales de 30 minutos cada uno. En cada control revisamos adherencia, energía, digestión y medidas, y ajustamos el plan según cómo te esté resultando. Incluye mensajería con tu nutricionista entre sesiones.');

INSERT INTO producto_imagenes (producto_id, archivo, texto, orden) VALUES
                                                                       (1, '/img/Image_proteina.jpg', 'Tarro de proteína vegetal de 1 kilo', 1),
                                                                       (1, '/img/detalle-scoop.svg', 'Medidor incluido en el envase', 2),
                                                                       (1, '/img/detalle-etiqueta.svg', 'Tabla de información nutricional', 3),
                                                                       (2, '/img/Image_snack.jpg', 'Caja con barras y snacks saludables surtidos', 1),
                                                                       (2, '/img/detalle-etiqueta.svg', 'Tabla de información nutricional', 2),
                                                                       (2, '/img/detalle-scoop.svg', 'Porción de referencia', 3),
                                                                       (3, '/img/Image_multivitaminico.jpg', 'Frasco de multivitamínico de 60 cápsulas', 1),
                                                                       (3, '/img/detalle-etiqueta.svg', 'Tabla de información nutricional', 2),
                                                                       (3, '/img/detalle-scoop.svg', 'Toma diaria recomendada', 3),
                                                                       (4, '/img/Image_planAlimenticio.jpg', 'Plan alimenticio en formato descargable', 1),
                                                                       (4, '/img/detalle-seguimiento.svg', 'Registro de avances del plan', 2),
                                                                       (4, '/img/detalle-agenda.svg', 'Organización semanal del plan', 3),
                                                                       (5, '/img/Image_consulta.jpg', 'Consulta nutricional por videollamada', 1),
                                                                       (5, '/img/detalle-agenda.svg', 'Agenda de horarios disponibles', 2),
                                                                       (5, '/img/detalle-seguimiento.svg', 'Informe de seguimiento', 3),
                                                                       (6, '/img/Image_control.jpg', 'Calendario con cuatro sesiones de control agendadas', 1),
                                                                       (6, '/img/detalle-seguimiento.svg', 'Gráfico de avances del acompañamiento', 2),
                                                                       (6, '/img/detalle-agenda.svg', 'Agenda de los controles quincenales', 3);

INSERT INTO producto_beneficios (producto_id, texto, orden) VALUES
                                                                (1, 'Despacho en 24 horas hábiles dentro de La Araucanía', 1),
                                                                (1, 'Envases sellados con lote y fecha de vencimiento visibles.', 2),
                                                                (1, 'Devolución sin costo dentro de 10 días si el producto llega dañado.', 3),
                                                                (2, 'Ideal para colación de media mañana o media tarde.', 1),
                                                                (2, 'Empaques individuales, fáciles de llevar en la mochila.', 2),
                                                                (2, 'Surtido rotativo según temporada, siempre 12 unidades.', 3),
                                                                (3, 'Dos meses de aporte diario en un solo frasco.', 1),
                                                                (3, 'Cápsula vegetal, apta para dieta vegana.', 2),
                                                                (3, 'Sin gluten, lactosa ni azúcares añadidos.', 3),
                                                                (4, 'Descarga inmediata después de la compra.', 1),
                                                                (4, 'Versión para imprimir y versión para el celular.', 2),
                                                                (4, 'Incluye alternativas vegetarianas para cada preparación.', 3),
                                                                (5, 'Horarios de lunes a sábado, incluso después de las 18:00.', 1),
                                                                (5, 'Informe escrito enviado dentro de las 24 horas siguientes.', 2),
                                                                (5, 'Puedes reagendar sin costo hasta 12 horas antes.', 3),
                                                                (6, 'Ahorro de $19.970 frente a comprar las sesiones por separado.', 1),
                                                                (6, 'Mensajería directa con tu nutricionista entre controles.', 2),
                                                                (6, 'Ajustes del plan en cada sesión, sin costo adicional.', 3);

INSERT INTO producto_ficha (producto_id, etiqueta, valor, orden) VALUES
                                                                     (1, 'Formato', 'Bolsa resellable de 1 kg', 1),
                                                                     (1, 'Porciones por envase', '33 porciones de 30 g', 2),
                                                                     (1, 'Proteína por porción', '24 g', 3),
                                                                     (1, 'Origen', 'Elaborado en Chile con insumos importados', 4),
                                                                     (1, 'Conservación', 'Lugar fresco y seco, lejos del sol directo', 5),
                                                                     (1, 'Duración', '18 meses desde la fecha de elaboración', 6),
                                                                     (2, 'Contenido', '12 unidades surtidas', 1),
                                                                     (2, 'Calorías por unidad', 'Entre 120 y 180 kcal', 2),
                                                                     (2, 'Sellos de advertencia', 'Ninguno', 3),
                                                                     (2, 'Apto para', 'Dieta vegetariana', 4),
                                                                     (2, 'Conservación', 'Ambiente seco, no refrigerar', 5),
                                                                     (2, 'Duración', '6 meses desde la fecha de envasado', 6),
                                                                     (3, 'Formato', 'Frasco con 60 cápsulas', 1),
                                                                     (3, 'Dosis sugerida', '1 cápsula diaria con el desayuno', 2),
                                                                     (3, 'Duración del envase', '60 días', 3),
                                                                     (3, 'Cápsula', 'Vegetal (HPMC)', 4),
                                                                     (3, 'Registro', 'Alimento de uso especial, resolución sanitaria vigente', 5),
                                                                     (3, 'Advertencia', 'No reemplaza una alimentación equilibrada', 6),
                                                                     (4, 'Formato', 'Archivo PDF de 48 páginas', 1),
                                                                     (4, 'Cobertura', '4 semanas de minuta completa', 2),
                                                                     (4, 'Incluye', 'Lista de compras, equivalencias y 20 recetas', 3),
                                                                     (4, 'Elaborado por', 'Nutricionistas colegiados de NutriVida', 4),
                                                                     (4, 'Entrega', 'Enlace de descarga inmediato', 5),
                                                                     (4, 'Actualizaciones', 'Acceso a nuevas versiones por 12 meses', 6),
                                                                     (5, 'Duración', '50 minutos', 1),
                                                                     (5, 'Modalidad', 'Videollamada (enlace enviado por correo)', 2),
                                                                     (5, 'Profesional', 'Nutricionista con registro vigente', 3),
                                                                     (5, 'Incluye', 'Informe escrito y minuta base de 7 días', 4),
                                                                     (5, 'Agenda', 'Lunes a sábado, 09:00 a 20:00', 5),
                                                                     (5, 'Reagendamiento', 'Sin costo hasta 12 horas antes', 6),
                                                                     (6, 'Sesiones', '4 controles de 30 minutos', 1),
                                                                     (6, 'Frecuencia', 'Cada dos semanas', 2),
                                                                     (6, 'Vigencia', '3 meses desde la primera sesión', 3),
                                                                     (6, 'Modalidad', 'Videollamada', 4),
                                                                     (6, 'Incluye', 'Ajustes del plan y mensajería entre sesiones', 5),
                                                                     (6, 'Valor por sesión', 'Equivale a $19.998 cada control', 6);

-- Las 16 regiones y sus 114 comunas, tal como las ofrece el formulario de registro
INSERT INTO regiones (id, nombre) VALUES
                                      (1, 'Arica y Parinacota'),
                                      (2, 'Tarapacá'),
                                      (3, 'Antofagasta'),
                                      (4, 'Atacama'),
                                      (5, 'Coquimbo'),
                                      (6, 'Valparaíso'),
                                      (7, 'Metropolitana de Santiago'),
                                      (8, 'Libertador General Bernardo O''Higgins'),
                                      (9, 'Maule'),
                                      (10, 'Ñuble'),
                                      (11, 'Biobío'),
                                      (12, 'La Araucanía'),
                                      (13, 'Los Ríos'),
                                      (14, 'Los Lagos'),
                                      (15, 'Aysén del General Carlos Ibáñez del Campo'),
                                      (16, 'Magallanes y de la Antártica Chilena');

INSERT INTO comunas (region_id, nombre) VALUES
                                            (1, 'Arica'),
                                            (1, 'Camarones'),
                                            (1, 'Putre'),
                                            (1, 'General Lagos'),
                                            (2, 'Iquique'),
                                            (2, 'Alto Hospicio'),
                                            (2, 'Pozo Almonte'),
                                            (2, 'Pica'),
                                            (2, 'Huara'),
                                            (3, 'Antofagasta'),
                                            (3, 'Calama'),
                                            (3, 'Tocopilla'),
                                            (3, 'Mejillones'),
                                            (3, 'Taltal'),
                                            (3, 'San Pedro de Atacama'),
                                            (4, 'Copiapó'),
                                            (4, 'Vallenar'),
                                            (4, 'Caldera'),
                                            (4, 'Chañaral'),
                                            (4, 'Huasco'),
                                            (4, 'Diego de Almagro'),
                                            (5, 'La Serena'),
                                            (5, 'Coquimbo'),
                                            (5, 'Ovalle'),
                                            (5, 'Illapel'),
                                            (5, 'Vicuña'),
                                            (5, 'Los Vilos'),
                                            (5, 'Salamanca'),
                                            (6, 'Valparaíso'),
                                            (6, 'Viña del Mar'),
                                            (6, 'Quilpué'),
                                            (6, 'Villa Alemana'),
                                            (6, 'San Antonio'),
                                            (6, 'Quillota'),
                                            (6, 'La Calera'),
                                            (6, 'Los Andes'),
                                            (6, 'San Felipe'),
                                            (6, 'Concón'),
                                            (7, 'Santiago'),
                                            (7, 'Providencia'),
                                            (7, 'Las Condes'),
                                            (7, 'Ñuñoa'),
                                            (7, 'La Florida'),
                                            (7, 'Maipú'),
                                            (7, 'Puente Alto'),
                                            (7, 'San Miguel'),
                                            (7, 'Recoleta'),
                                            (7, 'Independencia'),
                                            (7, 'La Reina'),
                                            (7, 'Vitacura'),
                                            (7, 'Peñalolén'),
                                            (7, 'Macul'),
                                            (7, 'Quilicura'),
                                            (7, 'Colina'),
                                            (7, 'Melipilla'),
                                            (7, 'Talagante'),
                                            (7, 'Buin'),
                                            (7, 'San Bernardo'),
                                            (8, 'Rancagua'),
                                            (8, 'San Fernando'),
                                            (8, 'Machalí'),
                                            (8, 'Rengo'),
                                            (8, 'Santa Cruz'),
                                            (8, 'Pichilemu'),
                                            (8, 'Graneros'),
                                            (9, 'Talca'),
                                            (9, 'Curicó'),
                                            (9, 'Linares'),
                                            (9, 'Constitución'),
                                            (9, 'Cauquenes'),
                                            (9, 'Molina'),
                                            (9, 'San Javier'),
                                            (10, 'Chillán'),
                                            (10, 'Chillán Viejo'),
                                            (10, 'San Carlos'),
                                            (10, 'Bulnes'),
                                            (10, 'Quirihue'),
                                            (10, 'Yungay'),
                                            (11, 'Concepción'),
                                            (11, 'Talcahuano'),
                                            (11, 'Los Ángeles'),
                                            (11, 'Chiguayante'),
                                            (11, 'San Pedro de la Paz'),
                                            (11, 'Coronel'),
                                            (11, 'Lota'),
                                            (11, 'Hualpén'),
                                            (12, 'Temuco'),
                                            (12, 'Padre Las Casas'),
                                            (12, 'Villarrica'),
                                            (12, 'Pucón'),
                                            (12, 'Angol'),
                                            (12, 'Victoria'),
                                            (12, 'Nueva Imperial'),
                                            (13, 'Valdivia'),
                                            (13, 'La Unión'),
                                            (13, 'Río Bueno'),
                                            (13, 'Panguipulli'),
                                            (13, 'Paillaco'),
                                            (13, 'Lanco'),
                                            (14, 'Puerto Montt'),
                                            (14, 'Osorno'),
                                            (14, 'Castro'),
                                            (14, 'Ancud'),
                                            (14, 'Puerto Varas'),
                                            (14, 'Calbuco'),
                                            (14, 'Frutillar'),
                                            (15, 'Coyhaique'),
                                            (15, 'Puerto Aysén'),
                                            (15, 'Chile Chico'),
                                            (15, 'Cochrane'),
                                            (16, 'Punta Arenas'),
                                            (16, 'Puerto Natales'),
                                            (16, 'Porvenir'),
                                            (16, 'Cabo de Hornos');

-- RUN con digito verificador valido (modulo 11), como exige validarRun()
INSERT INTO usuarios (id, run, nombre, apellidos, correo, contrasena, fecha_nacimiento,
                      region_id, comuna_id, objetivo, tipo_alimentacion, restricciones, rol) VALUES
                                                                                                 (1, '190110222', 'Administrador', 'NutriVida', 'admin@duoc.cl', 'admin123', NULL,
                                                                                                  12, 87, 'Mantener mi peso', 'Omnívora', NULL, 'ADMIN'),
                                                                                                 (2, '15345678K', 'Cliente', 'Pérez Soto', 'cliente@gmail.com', 'cliente123', NULL,
                                                                                                  7, 42, 'Alimentarme más saludable', 'Vegetariana', NULL, 'CLIENTE');

INSERT INTO ventas (id, fecha, usuario_id, total) VALUES
                                                      (1, '2026-11-01', 2, 50480),
                                                      (2, '2026-11-03', 2, 24990);

INSERT INTO venta_detalle (venta_id, producto_id, cantidad, precio_unitario, subtotal) VALUES
                                                                                           (1, 1, 2, 18990, 37980),
                                                                                           (1, 2, 1, 12500, 12500),
                                                                                           (2, 5, 1, 24990, 24990);

-- ============================================================
-- V3__ampliar_contrasena.sql
-- ============================================================

-- Las contraseñas pasan a guardarse hasheadas con BCrypt (60 caracteres),
-- por lo que la columna ya no puede ser VARCHAR(10).
ALTER TABLE usuarios MODIFY contrasena VARCHAR(100) NOT NULL;


-- ============================================================
-- V4__hashear_contrasenas.sql
-- ============================================================

-- Hashea con BCrypt las contraseñas de los usuarios iniciales (V2).
-- admin@duoc.cl      -> admin123
-- cliente@gmail.com  -> cliente123
UPDATE usuarios
SET contrasena = '$2a$10$Y94848pVJR0yxWD.C4TpBefRLCU9LbZepM4SxyPllNqQgjp0.tJVu'
WHERE correo = 'admin@duoc.cl' AND contrasena = 'admin123';

UPDATE usuarios
SET contrasena = '$2a$10$HpUkyC5udjknxvhbEb7eTeRBjx7KrodXj.722wJrW5ba.Q/6tagYS'
WHERE correo = 'cliente@gmail.com' AND contrasena = 'cliente123';

