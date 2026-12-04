-- ============================================================================
-- PROYECTO APLICATIVO DE BASE DE DATOS - EVALUACIÓN FINAL (EF)
-- Curso: Base de Datos (CIIN1020P) - UPN
-- Caso: Galavery Fruits (Comercio mayorista de frutas - La Victoria, Lima)
-- SGBD: MySQL 8.0 Community Edition (InnoDB, utf8mb4, ONLY_FULL_GROUP_BY)
-- Archivo: GalaveryFruits_EF_script_CORREGIDO.sql
-- Requisito: MySQL 8.0.16 o superior (CHECK aplicado por el servidor).
-- ADVERTENCIA: la primera sección elimina y recrea galavery_db. Respaldar antes si ya existe.
-- Ejecución: abrir como administrador en MySQL Workbench y ejecutar el script completo.
-- ============================================================================

-- ============================================================================
-- SECCIÓN 1: DDL - CREACIÓN DE BASE DE DATOS, TABLAS, RESTRICCIONES E ÍNDICES
-- ============================================================================

DROP DATABASE IF EXISTS galavery_db;
CREATE DATABASE galavery_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE galavery_db;

-- El informe declara modo estricto; se fija en esta sesión para reproducibilidad.
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- 1.1 Tablas independientes (catálogos y entidades maestras)

CREATE TABLE FRUTA (
    ID_FRUTA     INT AUTO_INCREMENT,
    NOMBRE_FRUTA VARCHAR(40) NOT NULL,
    CONSTRAINT pk_fruta PRIMARY KEY (ID_FRUTA),
    CONSTRAINT uq_fruta_nombre UNIQUE (NOMBRE_FRUTA)
) ENGINE=InnoDB;

CREATE TABLE PROVEEDOR (
    ID_PROVEEDOR INT AUTO_INCREMENT,
    RUC          CHAR(11)     NOT NULL,
    RAZON_SOCIAL VARCHAR(100) NOT NULL,
    TELEFONO     VARCHAR(15)  NOT NULL,
    ZONA_ORIGEN  VARCHAR(60)  NOT NULL,
    ACTIVO       TINYINT(1)   NOT NULL DEFAULT 1,
    CONSTRAINT pk_proveedor PRIMARY KEY (ID_PROVEEDOR),
    CONSTRAINT uq_proveedor_ruc UNIQUE (RUC),
    CONSTRAINT chk_proveedor_ruc CHECK (REGEXP_LIKE(RUC, '^[0-9]{11}$')),
    CONSTRAINT chk_proveedor_activo CHECK (ACTIVO IN (0, 1))
) ENGINE=InnoDB;

CREATE TABLE CLIENTE (
    ID_CLIENTE               INT AUTO_INCREMENT,
    TIPO_DOCUMENTO           ENUM('DNI', 'RUC') NOT NULL,
    DNI_RUC                  VARCHAR(11)        NOT NULL,
    NOMBRE_RAZON_SOCIAL      VARCHAR(100)       NOT NULL,
    TIPO_CLIENTE             ENUM('Mayorista', 'Restaurante', 'Bodega', 'Particular') NOT NULL,
    TELEFONO                 VARCHAR(15)        NOT NULL,
    DIRECCION                VARCHAR(150)       NULL,
    DISTRITO                 VARCHAR(50)        NULL,
    ACEPTA_TRATAMIENTO_DATOS TINYINT(1)         NOT NULL DEFAULT 0,
    FECHA_CONSENTIMIENTO     DATETIME           NULL,
    ACTIVO                   TINYINT(1)         NOT NULL DEFAULT 1,
    CONSTRAINT pk_cliente PRIMARY KEY (ID_CLIENTE),
    CONSTRAINT uq_cliente_dni_ruc UNIQUE (DNI_RUC),
    CONSTRAINT chk_cliente_documento CHECK (
        (TIPO_DOCUMENTO = 'DNI' AND REGEXP_LIKE(DNI_RUC, '^[0-9]{8}$')) OR
        (TIPO_DOCUMENTO = 'RUC' AND REGEXP_LIKE(DNI_RUC, '^[0-9]{11}$'))
    ),
    CONSTRAINT chk_cliente_consentimiento CHECK (
        (ACEPTA_TRATAMIENTO_DATOS = 0 AND FECHA_CONSENTIMIENTO IS NULL) OR
        (ACEPTA_TRATAMIENTO_DATOS = 1 AND FECHA_CONSENTIMIENTO IS NOT NULL)
    ),
    CONSTRAINT chk_cliente_activo CHECK (ACTIVO IN (0, 1))
) ENGINE=InnoDB;

CREATE TABLE EMPLEADO (
    ID_EMPLEADO            INT AUTO_INCREMENT,
    DNI                    CHAR(8)     NOT NULL,
    NOMBRE                 VARCHAR(50) NOT NULL,
    APELLIDO               VARCHAR(50) NOT NULL,
    TELEFONO               VARCHAR(15) NOT NULL,
    TIPO_EMPLEADO          ENUM('Administrador', 'Vendedor', 'Almacenero', 'Chofer') NOT NULL,
    ACTIVO                 TINYINT(1)  NOT NULL DEFAULT 1,
    SUPERVISOR_ID_EMPLEADO INT         NULL,
    CONSTRAINT pk_empleado PRIMARY KEY (ID_EMPLEADO),
    CONSTRAINT uq_empleado_dni UNIQUE (DNI),
    CONSTRAINT chk_empleado_dni CHECK (REGEXP_LIKE(DNI, '^[0-9]{8}$')),
    CONSTRAINT chk_empleado_activo CHECK (ACTIVO IN (0, 1)),
    CONSTRAINT fk_empleado_supervisor FOREIGN KEY (SUPERVISOR_ID_EMPLEADO)
        REFERENCES EMPLEADO (ID_EMPLEADO)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 1.2 Especialización disjunta de EMPLEADO

CREATE TABLE VENDEDOR (
    EMPLEADO_ID_EMPLEADO INT          NOT NULL,
    COMISION_PORC        DECIMAL(4,2) NOT NULL,
    CONSTRAINT pk_vendedor PRIMARY KEY (EMPLEADO_ID_EMPLEADO),
    CONSTRAINT chk_vendedor_comision CHECK (COMISION_PORC >= 0.00 AND COMISION_PORC <= 25.00),
    CONSTRAINT fk_vendedor_empleado FOREIGN KEY (EMPLEADO_ID_EMPLEADO)
        REFERENCES EMPLEADO (ID_EMPLEADO)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE ALMACENERO (
    EMPLEADO_ID_EMPLEADO INT NOT NULL,
    TURNO                ENUM('Madrugada', 'Mañana', 'Tarde') NOT NULL,
    CONSTRAINT pk_almacenero PRIMARY KEY (EMPLEADO_ID_EMPLEADO),
    CONSTRAINT fk_almacenero_empleado FOREIGN KEY (EMPLEADO_ID_EMPLEADO)
        REFERENCES EMPLEADO (ID_EMPLEADO)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE CHOFER (
    EMPLEADO_ID_EMPLEADO INT         NOT NULL,
    LICENCIA_CONDUCIR    VARCHAR(20) NOT NULL,
    PLACA                VARCHAR(10) NOT NULL,
    CONSTRAINT pk_chofer PRIMARY KEY (EMPLEADO_ID_EMPLEADO),
    CONSTRAINT uq_chofer_licencia UNIQUE (LICENCIA_CONDUCIR),
    CONSTRAINT uq_chofer_placa UNIQUE (PLACA),
    CONSTRAINT fk_chofer_empleado FOREIGN KEY (EMPLEADO_ID_EMPLEADO)
        REFERENCES EMPLEADO (ID_EMPLEADO)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 1.3 Catálogo de productos e inventario perecible por lote

CREATE TABLE PRODUCTO (
    ID_PRODUCTO     INT AUTO_INCREMENT,
    NOMBRE_PRODUCTO VARCHAR(60)  NOT NULL,
    VARIEDAD        VARCHAR(40)  NOT NULL,
    CALIBRE         VARCHAR(25)  NOT NULL,
    PRECIO_BASE_KG  DECIMAL(8,2) NOT NULL,
    AFECTACION_IGV  ENUM('Exonerado', 'Gravado') NOT NULL DEFAULT 'Exonerado',
    ACTIVO          TINYINT(1)   NOT NULL DEFAULT 1,
    FRUTA_ID_FRUTA  INT          NOT NULL,
    CONSTRAINT pk_producto PRIMARY KEY (ID_PRODUCTO),
    CONSTRAINT uq_producto_presentacion UNIQUE (FRUTA_ID_FRUTA, VARIEDAD, CALIBRE),
    CONSTRAINT chk_producto_precio CHECK (PRECIO_BASE_KG > 0),
    CONSTRAINT chk_producto_activo CHECK (ACTIVO IN (0, 1)),
    CONSTRAINT fk_producto_fruta FOREIGN KEY (FRUTA_ID_FRUTA)
        REFERENCES FRUTA (ID_FRUTA)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE LOTE (
    ID_LOTE                INT AUTO_INCREMENT,
    CODIGO_LOTE            VARCHAR(20)   NOT NULL,
    FECHA_INGRESO          DATE          NOT NULL,
    FECHA_LIMITE_VENTA     DATE          NOT NULL,
    KG_INGRESADOS          DECIMAL(10,2) NOT NULL,
    COSTO_KG               DECIMAL(8,2)  NOT NULL,
    PRODUCTO_ID_PRODUCTO   INT           NOT NULL,
    PROVEEDOR_ID_PROVEEDOR INT           NOT NULL,
    ALMACENERO_ID_EMPLEADO INT           NOT NULL,
    CONSTRAINT pk_lote PRIMARY KEY (ID_LOTE),
    CONSTRAINT uq_lote_codigo UNIQUE (CODIGO_LOTE),
    CONSTRAINT chk_lote_fechas CHECK (FECHA_LIMITE_VENTA >= FECHA_INGRESO),
    CONSTRAINT chk_lote_kg CHECK (KG_INGRESADOS > 0),
    CONSTRAINT chk_lote_costo CHECK (COSTO_KG > 0),
    CONSTRAINT fk_lote_producto FOREIGN KEY (PRODUCTO_ID_PRODUCTO)
        REFERENCES PRODUCTO (ID_PRODUCTO)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_lote_proveedor FOREIGN KEY (PROVEEDOR_ID_PROVEEDOR)
        REFERENCES PROVEEDOR (ID_PROVEEDOR)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_lote_almacenero FOREIGN KEY (ALMACENERO_ID_EMPLEADO)
        REFERENCES ALMACENERO (EMPLEADO_ID_EMPLEADO)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE MERMA (
    ID_MERMA               INT AUTO_INCREMENT,
    FECHA_MERMA            DATE         NOT NULL,
    KG_MERMA               DECIMAL(8,2) NOT NULL,
    MOTIVO                 ENUM('Maduración', 'Hongos', 'Golpes', 'Deshidratación', 'Transporte', 'Otro') NOT NULL,
    LOTE_ID_LOTE           INT          NOT NULL,
    ALMACENERO_ID_EMPLEADO INT          NOT NULL,
    CONSTRAINT pk_merma PRIMARY KEY (ID_MERMA),
    CONSTRAINT chk_merma_kg CHECK (KG_MERMA > 0),
    CONSTRAINT fk_merma_lote FOREIGN KEY (LOTE_ID_LOTE)
        REFERENCES LOTE (ID_LOTE)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_merma_almacenero FOREIGN KEY (ALMACENERO_ID_EMPLEADO)
        REFERENCES ALMACENERO (EMPLEADO_ID_EMPLEADO)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 1.4 Operaciones comerciales, facturación y cobranza

CREATE TABLE PEDIDO (
    ID_PEDIDO            INT AUTO_INCREMENT,
    FECHA_PEDIDO         DATE NOT NULL,
    FECHA_ENTREGA        DATE NOT NULL,
    ESTADO_PEDIDO        ENUM('Pendiente', 'En reparto', 'Entregado', 'Anulado') NOT NULL DEFAULT 'Pendiente',
    TIPO_ENTREGA         ENUM('Recojo', 'Reparto') NOT NULL,
    DIAS_CREDITO         INT  NOT NULL DEFAULT 0,
    CLIENTE_ID_CLIENTE   INT  NOT NULL,
    VENDEDOR_ID_EMPLEADO INT  NOT NULL,
    CHOFER_ID_EMPLEADO   INT  NULL,
    CONSTRAINT pk_pedido PRIMARY KEY (ID_PEDIDO),
    CONSTRAINT chk_pedido_fechas CHECK (FECHA_ENTREGA >= FECHA_PEDIDO),
    CONSTRAINT chk_pedido_credito CHECK (DIAS_CREDITO >= 0),
    CONSTRAINT chk_pedido_chofer_entrega CHECK (
        (TIPO_ENTREGA = 'Recojo'  AND CHOFER_ID_EMPLEADO IS NULL) OR
        (TIPO_ENTREGA = 'Reparto' AND CHOFER_ID_EMPLEADO IS NOT NULL)
    ),
    CONSTRAINT fk_pedido_cliente FOREIGN KEY (CLIENTE_ID_CLIENTE)
        REFERENCES CLIENTE (ID_CLIENTE)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,
    CONSTRAINT fk_pedido_vendedor FOREIGN KEY (VENDEDOR_ID_EMPLEADO)
        REFERENCES VENDEDOR (EMPLEADO_ID_EMPLEADO)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,
    CONSTRAINT fk_pedido_chofer FOREIGN KEY (CHOFER_ID_EMPLEADO)
        REFERENCES CHOFER (EMPLEADO_ID_EMPLEADO)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE DETALLE_PEDIDO (
    ID_DETALLE       INT AUTO_INCREMENT,
    CANTIDAD_KG      DECIMAL(8,2) NOT NULL,
    PRECIO_KG        DECIMAL(8,2) NOT NULL,
    PEDIDO_ID_PEDIDO INT          NOT NULL,
    LOTE_ID_LOTE     INT          NOT NULL,
    CONSTRAINT pk_detalle_pedido PRIMARY KEY (ID_DETALLE),
    CONSTRAINT uq_detalle_pedido_lote UNIQUE (PEDIDO_ID_PEDIDO, LOTE_ID_LOTE),
    CONSTRAINT chk_detalle_cantidad CHECK (CANTIDAD_KG > 0),
    CONSTRAINT chk_detalle_precio CHECK (PRECIO_KG > 0),
    CONSTRAINT fk_detalle_pedido FOREIGN KEY (PEDIDO_ID_PEDIDO)
        REFERENCES PEDIDO (ID_PEDIDO)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_detalle_lote FOREIGN KEY (LOTE_ID_LOTE)
        REFERENCES LOTE (ID_LOTE)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE COMPROBANTE (
    ID_COMPROBANTE   INT AUTO_INCREMENT,
    SERIE            CHAR(4)       NOT NULL,
    CORRELATIVO      CHAR(8)       NOT NULL,
    TIPO_COMPROBANTE ENUM('Boleta', 'Factura') NOT NULL,
    FECHA_EMISION    DATE          NOT NULL,
    OP_EXONERADA     DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    OP_GRAVADA       DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    IGV              DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    TOTAL_FINAL      DECIMAL(10,2) NOT NULL,
    PEDIDO_ID_PEDIDO INT           NOT NULL,
    CONSTRAINT pk_comprobante PRIMARY KEY (ID_COMPROBANTE),
    CONSTRAINT uq_comprobante_pedido UNIQUE (PEDIDO_ID_PEDIDO),
    CONSTRAINT uq_comprobante_fiscal UNIQUE (TIPO_COMPROBANTE, SERIE, CORRELATIVO),
    CONSTRAINT chk_comp_montos_no_neg CHECK (
        OP_EXONERADA >= 0 AND OP_GRAVADA >= 0 AND IGV >= 0 AND TOTAL_FINAL > 0
    ),
    CONSTRAINT chk_comp_igv_18 CHECK (IGV = ROUND(OP_GRAVADA * 0.18, 2)),
    CONSTRAINT chk_comp_total CHECK (TOTAL_FINAL = OP_EXONERADA + OP_GRAVADA + IGV),
    CONSTRAINT fk_comprobante_pedido FOREIGN KEY (PEDIDO_ID_PEDIDO)
        REFERENCES PEDIDO (ID_PEDIDO)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE PAGO (
    ID_PAGO                    INT AUTO_INCREMENT,
    FECHA_PAGO                 DATE          NOT NULL,
    MONTO                      DECIMAL(10,2) NOT NULL,
    METODO                     ENUM('Efectivo', 'Transferencia', 'Yape', 'Plin', 'Tarjeta') NOT NULL,
    NRO_OPERACION              VARCHAR(30)   NULL,
    COMPROBANTE_ID_COMPROBANTE INT           NOT NULL,
    CONSTRAINT pk_pago PRIMARY KEY (ID_PAGO),
    CONSTRAINT chk_pago_monto CHECK (MONTO > 0),
    CONSTRAINT fk_pago_comprobante FOREIGN KEY (COMPROBANTE_ID_COMPROBANTE)
        REFERENCES COMPROBANTE (ID_COMPROBANTE)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 1.5 Índices estratégicos para consultas operativas y analíticas
CREATE INDEX idx_lote_fecha_limite  ON LOTE (FECHA_LIMITE_VENTA);
CREATE INDEX idx_merma_fecha        ON MERMA (FECHA_MERMA);
CREATE INDEX idx_pedido_estado_ent  ON PEDIDO (ESTADO_PEDIDO, FECHA_ENTREGA);
CREATE INDEX idx_pedido_fecha       ON PEDIDO (FECHA_PEDIDO);
CREATE INDEX idx_comp_fecha_emision ON COMPROBANTE (FECHA_EMISION);
CREATE INDEX idx_pago_fecha         ON PAGO (FECHA_PAGO);


-- ============================================================================
-- SECCIÓN 2: DML - CARGA DE DATOS DE PRUEBA (DOMINIO PERUANO, DATOS FICTICIOS)
-- Nota: Las fechas son relativas a CURDATE() para que las alertas funcionen
--       en cualquier fecha de ejecución.
-- ============================================================================

INSERT INTO FRUTA (NOMBRE_FRUTA) VALUES
    ('Arándano'),
    ('Pitahaya'),
    ('Tamarindo');

INSERT INTO PROVEEDOR (RUC, RAZON_SOCIAL, TELEFONO, ZONA_ORIGEN) VALUES
    ('20512345671', 'Agrícola Virú Berries S.A.C.',         '944112233', 'La Libertad - Virú'),
    ('20604567892', 'Agroexportadora Campos de Olmos S.A.C.', '979223344', 'Lambayeque - Olmos'),
    ('20559876543', 'Productores del Valle de Huaral S.R.L.', '987334455', 'Lima - Huaral');

INSERT INTO CLIENTE (
    TIPO_DOCUMENTO, DNI_RUC, NOMBRE_RAZON_SOCIAL, TIPO_CLIENTE,
    TELEFONO, DIRECCION, DISTRITO, ACEPTA_TRATAMIENTO_DATOS, FECHA_CONSENTIMIENTO
) VALUES
    ('RUC', '20548791234', 'Distribuidora Frutas del Sur S.A.C.', 'Mayorista',
     '981234567', 'Av. Nicolás Arriola 1420', 'La Victoria', 1, DATE_SUB(NOW(), INTERVAL 45 DAY)),
    ('RUC', '20601234568', 'Restaurante Amazónico El Tambo S.A.C.', 'Restaurante',
     '992345678', 'Av. Conquistadores 510', 'San Isidro', 1, DATE_SUB(NOW(), INTERVAL 40 DAY)),
    ('RUC', '10432198765', 'Bodega y Frutería San Luis E.I.R.L.', 'Bodega',
     '985456789', 'Av. Rosa Toro 845', 'San Luis', 1, DATE_SUB(NOW(), INTERVAL 35 DAY)),
    ('DNI', '45891234', 'Hugo Mendoza Barranca', 'Mayorista',
     '960112233', 'Jr. José Gálvez 320', 'Barranca', 1, DATE_SUB(NOW(), INTERVAL 30 DAY)),
    ('DNI', '72345678', 'Carmen Rosa Paredes Quispe', 'Particular',
     '951223344', NULL, 'La Victoria', 0, NULL);

INSERT INTO EMPLEADO (DNI, NOMBRE, APELLIDO, TELEFONO, TIPO_EMPLEADO, SUPERVISOR_ID_EMPLEADO) VALUES
    ('41234567', 'Carlos', 'Huamán Quispe',   '999000111', 'Administrador', NULL),
    ('45678901', 'Luis',   'Torres Mendoza',  '988111222', 'Vendedor',      1),
    ('46789012', 'Ana',    'Morales Paredes', '988222333', 'Vendedor',      1),
    ('47890123', 'Jorge',  'Salazar Ríos',    '988333444', 'Almacenero',    1),
    ('48901234', 'Pedro',  'Rojas Castillo',  '988444555', 'Almacenero',    1),
    ('49012345', 'Marco',  'Vargas León',     '988555666', 'Chofer',        1),
    ('49123456', 'José',   'Ramírez Flores',  '988666777', 'Chofer',        1);

INSERT INTO VENDEDOR (EMPLEADO_ID_EMPLEADO, COMISION_PORC) VALUES
    (2, 3.50),
    (3, 3.00);

INSERT INTO ALMACENERO (EMPLEADO_ID_EMPLEADO, TURNO) VALUES
    (4, 'Mañana'),
    (5, 'Madrugada');

INSERT INTO CHOFER (EMPLEADO_ID_EMPLEADO, LICENCIA_CONDUCIR, PLACA) VALUES
    (6, 'Q49012345', 'B4X-812'),
    (7, 'Q49123456', 'C7K-405');

INSERT INTO PRODUCTO (NOMBRE_PRODUCTO, VARIEDAD, CALIBRE, PRECIO_BASE_KG, AFECTACION_IGV, FRUTA_ID_FRUTA) VALUES
    ('Arándano Fresco Ventura',       'Ventura',          'Jumbo (18mm+)',   18.00, 'Exonerado', 1),
    ('Arándano Fresco Biloxi',        'Biloxi',           'Estándar (14mm)', 14.50, 'Exonerado', 1),
    ('Pulpa Congelada de Arándano',   'Biloxi Procesado', 'Bolsa 1 kg',      22.00, 'Gravado',   1),
    ('Pitahaya Amarilla Palora',      'Palora',           'Calidad I',       16.00, 'Exonerado', 2),
    ('Pitahaya Roja American Beauty', 'American Beauty',  'Calidad I',       14.00, 'Exonerado', 2),
    ('Tamarindo Fresco en Vaina',     'Criollo',          'Selección',        9.00, 'Exonerado', 3),
    ('Arándano Fresco Sekoya',        'Sekoya Pop',       'Super Jumbo',     24.00, 'Exonerado', 1);

INSERT INTO LOTE (
    CODIGO_LOTE, FECHA_INGRESO, FECHA_LIMITE_VENTA, KG_INGRESADOS, COSTO_KG,
    PRODUCTO_ID_PRODUCTO, PROVEEDOR_ID_PROVEEDOR, ALMACENERO_ID_EMPLEADO
) VALUES
    ('LOTE-2026-001', DATE_SUB(CURDATE(), INTERVAL 40 DAY), DATE_SUB(CURDATE(), INTERVAL 25 DAY), 250.00, 11.50, 1, 1, 4),
    ('LOTE-2026-002', DATE_SUB(CURDATE(), INTERVAL 35 DAY), DATE_SUB(CURDATE(), INTERVAL 20 DAY), 180.00, 10.00, 4, 2, 5),
    ('LOTE-2026-003', DATE_SUB(CURDATE(), INTERVAL 12 DAY), DATE_SUB(CURDATE(), INTERVAL  1 DAY), 150.00,  9.00, 2, 1, 4),
    ('LOTE-2026-004', DATE_SUB(CURDATE(), INTERVAL  8 DAY), DATE_ADD(CURDATE(), INTERVAL  3 DAY), 180.00,  8.50, 5, 3, 5),
    ('LOTE-2026-005', DATE_SUB(CURDATE(), INTERVAL 20 DAY), DATE_ADD(CURDATE(), INTERVAL 60 DAY), 160.00, 14.00, 3, 1, 4),
    ('LOTE-2026-006', DATE_SUB(CURDATE(), INTERVAL  4 DAY), DATE_ADD(CURDATE(), INTERVAL  6 DAY), 160.00, 11.80, 1, 2, 5),
    ('LOTE-2026-007', DATE_SUB(CURDATE(), INTERVAL  5 DAY), DATE_ADD(CURDATE(), INTERVAL 15 DAY), 150.00,  5.50, 6, 3, 4);

INSERT INTO MERMA (FECHA_MERMA, KG_MERMA, MOTIVO, LOTE_ID_LOTE, ALMACENERO_ID_EMPLEADO) VALUES
    (DATE_SUB(CURDATE(), INTERVAL 32 DAY), 12.00, 'Maduración',     1, 4),
    (DATE_SUB(CURDATE(), INTERVAL 28 DAY), 15.00, 'Golpes',         2, 5),
    (DATE_SUB(CURDATE(), INTERVAL  4 DAY), 10.00, 'Hongos',         3, 4),
    (DATE_SUB(CURDATE(), INTERVAL  2 DAY),  6.00, 'Deshidratación', 4, 5),
    (DATE_SUB(CURDATE(), INTERVAL  1 DAY),  4.00, 'Transporte',     6, 5);

INSERT INTO PEDIDO (
    FECHA_PEDIDO, FECHA_ENTREGA, ESTADO_PEDIDO, TIPO_ENTREGA, DIAS_CREDITO,
    CLIENTE_ID_CLIENTE, VENDEDOR_ID_EMPLEADO, CHOFER_ID_EMPLEADO
) VALUES
    -- P1: Crédito 15 días, vencido con pagos parciales
    (DATE_SUB(CURDATE(), INTERVAL 38 DAY), DATE_SUB(CURDATE(), INTERVAL 37 DAY), 'Entregado',  'Reparto', 15, 1, 2, 6),
    -- P2: Crédito 10 días, vencido sin ningún pago (mezcla exonerado + gravado)
    (DATE_SUB(CURDATE(), INTERVAL 34 DAY), DATE_SUB(CURDATE(), INTERVAL 33 DAY), 'Entregado',  'Reparto', 10, 2, 3, 7),
    -- P3: Contado, recojo en tienda, pagado completo
    (DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_SUB(CURDATE(), INTERVAL 10 DAY), 'Entregado',  'Recojo',   0, 3, 2, NULL),
    -- P4: Crédito 7 días, vencido con pago parcial (mezcla exonerado + gravado)
    (DATE_SUB(CURDATE(), INTERVAL  9 DAY), DATE_SUB(CURDATE(), INTERVAL  9 DAY), 'Entregado',  'Reparto',  7, 4, 2, 6),
    -- P5: Crédito 15 días, vigente
    (DATE_SUB(CURDATE(), INTERVAL  3 DAY), DATE_SUB(CURDATE(), INTERVAL  2 DAY), 'Entregado',  'Reparto', 15, 1, 3, 7),
    -- P6: Contado, particular, recojo en tienda
    (DATE_SUB(CURDATE(), INTERVAL  2 DAY), DATE_SUB(CURDATE(), INTERVAL  2 DAY), 'Entregado',  'Recojo',   0, 5, 3, NULL),
    -- P7: Atrasado (en reparto con fecha de entrega vencida, aún sin comprobante)
    (DATE_SUB(CURDATE(), INTERVAL  4 DAY), DATE_SUB(CURDATE(), INTERVAL  1 DAY), 'En reparto', 'Reparto',  7, 2, 2, 6),
    -- P8: Anulado (para verificar exclusión en stock y ventas)
    (DATE_SUB(CURDATE(), INTERVAL  6 DAY), DATE_SUB(CURDATE(), INTERVAL  5 DAY), 'Anulado',    'Recojo',   0, 3, 3, NULL);

INSERT INTO DETALLE_PEDIDO (CANTIDAD_KG, PRECIO_KG, PEDIDO_ID_PEDIDO, LOTE_ID_LOTE) VALUES
    -- Pedido 1 (Exo: 120*16.50 + 90*15.00 = 3330.00)
    (120.00, 16.50, 1, 1),
    ( 90.00, 15.00, 1, 2),
    -- Pedido 2 (Exo: 80*18.00 = 1440.00 | Grav: 50*22.00 = 1100.00 | IGV: 198.00 | Total: 2738.00)
    ( 80.00, 18.00, 2, 1),
    ( 50.00, 22.00, 2, 5),
    -- Pedido 3 (Exo: 80*13.50 + 60*16.00 = 2040.00)
    ( 80.00, 13.50, 3, 3),
    ( 60.00, 16.00, 3, 2),
    -- Pedido 4 (Exo: 100*13.00 + 70*9.00 = 1930.00 | Grav: 60*20.00 = 1200.00 | IGV: 216.00 | Total: 3346.00)
    (100.00, 13.00, 4, 4),
    ( 60.00, 20.00, 4, 5),
    ( 70.00,  9.00, 4, 7),
    -- Pedido 5 (Exo: 100*17.50 + 40*14.00 = 2310.00)
    (100.00, 17.50, 5, 6),
    ( 40.00, 14.00, 5, 4),
    -- Pedido 6 (Exo: 15*18.00 + 20*9.00 = 450.00)
    ( 15.00, 18.00, 6, 6),
    ( 20.00,  9.00, 6, 7),
    -- Pedido 7 (En reparto - atrasado)
    ( 40.00, 14.50, 7, 3),
    ( 25.00, 18.00, 7, 6),
    -- Pedido 8 (Anulado)
    ( 30.00,  9.00, 8, 7);

INSERT INTO COMPROBANTE (
    SERIE, CORRELATIVO, TIPO_COMPROBANTE, FECHA_EMISION,
    OP_EXONERADA, OP_GRAVADA, IGV, TOTAL_FINAL, PEDIDO_ID_PEDIDO
) VALUES
    ('F001', '00000101', 'Factura', DATE_SUB(CURDATE(), INTERVAL 37 DAY), 3330.00,    0.00,   0.00, 3330.00, 1),
    ('F001', '00000102', 'Factura', DATE_SUB(CURDATE(), INTERVAL 33 DAY), 1440.00, 1100.00, 198.00, 2738.00, 2),
    ('F001', '00000103', 'Factura', DATE_SUB(CURDATE(), INTERVAL 10 DAY), 2040.00,    0.00,   0.00, 2040.00, 3),
    ('B001', '00000201', 'Boleta',  DATE_SUB(CURDATE(), INTERVAL  9 DAY), 1930.00, 1200.00, 216.00, 3346.00, 4),
    ('F001', '00000104', 'Factura', DATE_SUB(CURDATE(), INTERVAL  2 DAY), 2310.00,    0.00,   0.00, 2310.00, 5),
    ('B001', '00000202', 'Boleta',  DATE_SUB(CURDATE(), INTERVAL  2 DAY),  450.00,    0.00,   0.00,  450.00, 6);

INSERT INTO PAGO (FECHA_PAGO, MONTO, METODO, NRO_OPERACION, COMPROBANTE_ID_COMPROBANTE) VALUES
    (DATE_SUB(CURDATE(), INTERVAL 30 DAY), 1500.00, 'Transferencia', 'OP-884120', 1),
    (DATE_SUB(CURDATE(), INTERVAL 20 DAY),  830.00, 'Transferencia', 'OP-889451', 1),
    (DATE_SUB(CURDATE(), INTERVAL 10 DAY), 2040.00, 'Yape',          'YP-441029', 3),
    (DATE_SUB(CURDATE(), INTERVAL  6 DAY), 1000.00, 'Plin',          'PL-992014', 4),
    (DATE_SUB(CURDATE(), INTERVAL  1 DAY), 1000.00, 'Transferencia', 'OP-910332', 5),
    (DATE_SUB(CURDATE(), INTERVAL  2 DAY),  450.00, 'Efectivo',      NULL,        6);


-- ============================================================================
-- SECCIÓN 3: PRUEBAS DE VERIFICACIÓN DE INTEGRIDAD (EJECUTAR UNA POR UNA)
-- Descomentar y ejecutar UNA prueba a la vez en MySQL Workbench para capturar el error esperado.
-- Las pruebas permanecen comentadas para que el script principal termine sin errores.
-- ============================================================================

-- T1: FOREIGN KEY - Pedido con cliente inexistente (Esperado: Error Code 1452)
-- INSERT INTO PEDIDO (FECHA_PEDIDO, FECHA_ENTREGA, ESTADO_PEDIDO, TIPO_ENTREGA, DIAS_CREDITO, CLIENTE_ID_CLIENTE, VENDEDOR_ID_EMPLEADO, CHOFER_ID_EMPLEADO)
-- VALUES (CURDATE(), CURDATE(), 'Pendiente', 'Recojo', 0, 999, 2, NULL);

-- T2: FOREIGN KEY (RESTRICT) - Eliminar cliente con pedidos asociados (Esperado: Error Code 1451)
-- DELETE FROM CLIENTE WHERE ID_CLIENTE = 1;

-- T3: UNIQUE - Insertar cliente con DNI/RUC duplicado (Esperado: Error Code 1062)
-- INSERT INTO CLIENTE (TIPO_DOCUMENTO, DNI_RUC, NOMBRE_RAZON_SOCIAL, TIPO_CLIENTE, TELEFONO, ACEPTA_TRATAMIENTO_DATOS, FECHA_CONSENTIMIENTO)
-- VALUES ('RUC', '20548791234', 'Cliente Duplicado S.A.C.', 'Mayorista', '999888777', 1, NOW());

-- T4: CHECK - Insertar detalle de pedido con CANTIDAD_KG = 0 (Esperado: Error Code 3819)
-- INSERT INTO DETALLE_PEDIDO (CANTIDAD_KG, PRECIO_KG, PEDIDO_ID_PEDIDO, LOTE_ID_LOTE)
-- VALUES (0.00, 18.00, 6, 1);

-- T5: UNIQUE (Relación 1:1) - Emitir segundo comprobante al mismo pedido (Esperado: Error Code 1062)
-- INSERT INTO COMPROBANTE (SERIE, CORRELATIVO, TIPO_COMPROBANTE, FECHA_EMISION, OP_EXONERADA, OP_GRAVADA, IGV, TOTAL_FINAL, PEDIDO_ID_PEDIDO)
-- VALUES ('F001', '00000199', 'Factura', CURDATE(), 100.00, 0.00, 0.00, 100.00, 1);

-- T6: CHECK (Regla de negocio) - Pedido de Recojo con chofer asignado (Esperado: Error Code 3819)
-- INSERT INTO PEDIDO (FECHA_PEDIDO, FECHA_ENTREGA, ESTADO_PEDIDO, TIPO_ENTREGA, DIAS_CREDITO, CLIENTE_ID_CLIENTE, VENDEDOR_ID_EMPLEADO, CHOFER_ID_EMPLEADO)
-- VALUES (CURDATE(), CURDATE(), 'Pendiente', 'Recojo', 0, 1, 2, 6);


-- ============================================================================
-- SECCIÓN 4: VISTAS DIFERENCIADAS POR PERFIL DE USUARIO (SQL SECURITY DEFINER)
-- ============================================================================

-- Vista 1: Operadores (Vendedor y Almacenero)
-- Expone ID_LOTE y stock disponible sin revelar COSTO_KG ni PROVEEDOR.
CREATE OR REPLACE SQL SECURITY DEFINER VIEW V_STOCK_LOTES AS
SELECT
    l.ID_LOTE,
    l.CODIGO_LOTE,
    f.NOMBRE_FRUTA,
    pr.NOMBRE_PRODUCTO,
    pr.VARIEDAD,
    pr.CALIBRE,
    l.FECHA_LIMITE_VENTA,
    (l.KG_INGRESADOS
     - COALESCE(v.KG_VENDIDOS, 0.00)
     - COALESCE(m.KG_MERMA, 0.00)) AS STOCK_KG
FROM LOTE l
INNER JOIN PRODUCTO pr ON l.PRODUCTO_ID_PRODUCTO = pr.ID_PRODUCTO
INNER JOIN FRUTA f     ON pr.FRUTA_ID_FRUTA = f.ID_FRUTA
LEFT JOIN (
    SELECT d.LOTE_ID_LOTE, SUM(d.CANTIDAD_KG) AS KG_VENDIDOS
    FROM DETALLE_PEDIDO d
    INNER JOIN PEDIDO p ON d.PEDIDO_ID_PEDIDO = p.ID_PEDIDO
    WHERE p.ESTADO_PEDIDO <> 'Anulado'
    GROUP BY d.LOTE_ID_LOTE
) v ON l.ID_LOTE = v.LOTE_ID_LOTE
LEFT JOIN (
    SELECT LOTE_ID_LOTE, SUM(KG_MERMA) AS KG_MERMA
    FROM MERMA
    GROUP BY LOTE_ID_LOTE
) m ON l.ID_LOTE = m.LOTE_ID_LOTE;

-- Vista 2: Vendedor (lista operativa de choferes activos sin DNI, teléfono ni licencia)
CREATE OR REPLACE SQL SECURITY DEFINER VIEW V_CHOFERES_REPARTO AS
SELECT
    e.ID_EMPLEADO AS ID_CHOFER,
    CONCAT(e.NOMBRE, ' ', e.APELLIDO) AS NOMBRE_CHOFER,
    ch.PLACA
FROM EMPLEADO e
INNER JOIN CHOFER ch ON e.ID_EMPLEADO = ch.EMPLEADO_ID_EMPLEADO
WHERE e.ACTIVO = 1;

-- Vista 3: Consultor (Contador / Gerencia)
-- Solo datos agregados por periodo, fruta y afectación IGV; cero datos personales.
CREATE OR REPLACE SQL SECURITY DEFINER VIEW V_RESUMEN_VENTAS_CONSULTOR AS
SELECT
    DATE_FORMAT(c.FECHA_EMISION, '%Y-%m') AS PERIODO,
    f.NOMBRE_FRUTA,
    pr.AFECTACION_IGV,
    COUNT(DISTINCT c.ID_COMPROBANTE)      AS COMPROBANTES_EMITIDOS,
    SUM(d.CANTIDAD_KG)                    AS KG_VENDIDOS,
    SUM(d.CANTIDAD_KG * d.PRECIO_KG)      AS VENTAS_BASE_SOLES
FROM COMPROBANTE c
INNER JOIN PEDIDO p         ON c.PEDIDO_ID_PEDIDO = p.ID_PEDIDO
INNER JOIN DETALLE_PEDIDO d ON p.ID_PEDIDO = d.PEDIDO_ID_PEDIDO
INNER JOIN LOTE l           ON d.LOTE_ID_LOTE = l.ID_LOTE
INNER JOIN PRODUCTO pr      ON l.PRODUCTO_ID_PRODUCTO = pr.ID_PRODUCTO
INNER JOIN FRUTA f          ON pr.FRUTA_ID_FRUTA = f.ID_FRUTA
WHERE p.ESTADO_PEDIDO <> 'Anulado'
GROUP BY DATE_FORMAT(c.FECHA_EMISION, '%Y-%m'), f.NOMBRE_FRUTA, pr.AFECTACION_IGV;


-- ============================================================================
-- SECCIÓN 5: CATÁLOGO DE 15 CONSULTAS SQL COMPLEJAS (RC-01 A RC-06)
-- ============================================================================

-- Consulta 1 (RC-01): Stock disponible por lote (Subconsultas correlacionadas)
SELECT
    l.ID_LOTE,
    l.CODIGO_LOTE,
    f.NOMBRE_FRUTA,
    pr.NOMBRE_PRODUCTO,
    l.FECHA_INGRESO,
    l.KG_INGRESADOS,
    COALESCE((
        SELECT SUM(d.CANTIDAD_KG)
        FROM DETALLE_PEDIDO d
        INNER JOIN PEDIDO p ON d.PEDIDO_ID_PEDIDO = p.ID_PEDIDO
        WHERE d.LOTE_ID_LOTE = l.ID_LOTE
          AND p.ESTADO_PEDIDO <> 'Anulado'
    ), 0.00) AS KG_VENDIDOS,
    COALESCE((
        SELECT SUM(m.KG_MERMA)
        FROM MERMA m
        WHERE m.LOTE_ID_LOTE = l.ID_LOTE
    ), 0.00) AS KG_MERMA,
    (l.KG_INGRESADOS
     - COALESCE((
         SELECT SUM(d.CANTIDAD_KG)
         FROM DETALLE_PEDIDO d
         INNER JOIN PEDIDO p ON d.PEDIDO_ID_PEDIDO = p.ID_PEDIDO
         WHERE d.LOTE_ID_LOTE = l.ID_LOTE
           AND p.ESTADO_PEDIDO <> 'Anulado'
       ), 0.00)
     - COALESCE((
         SELECT SUM(m.KG_MERMA)
         FROM MERMA m
         WHERE m.LOTE_ID_LOTE = l.ID_LOTE
       ), 0.00)) AS STOCK_DISPONIBLE_KG
FROM LOTE l
INNER JOIN PRODUCTO pr ON l.PRODUCTO_ID_PRODUCTO = pr.ID_PRODUCTO
INNER JOIN FRUTA f     ON pr.FRUTA_ID_FRUTA = f.ID_FRUTA
ORDER BY l.ID_LOTE;

-- Consulta 2 (RC-01): Alerta de lotes vencidos o por vencer en <= 7 días con stock disponible
SELECT
    v.ID_LOTE,
    v.CODIGO_LOTE,
    v.NOMBRE_FRUTA,
    v.NOMBRE_PRODUCTO,
    v.FECHA_LIMITE_VENTA,
    DATEDIFF(v.FECHA_LIMITE_VENTA, CURDATE()) AS DIAS_RESTANTES,
    v.STOCK_KG,
    CASE
        WHEN v.FECHA_LIMITE_VENTA < CURDATE() THEN 'VENCIDO'
        ELSE 'POR VENCER (<=7 DÍAS)'
    END AS ALERTA
FROM V_STOCK_LOTES v
WHERE v.STOCK_KG > 0
  AND v.FECHA_LIMITE_VENTA <= DATE_ADD(CURDATE(), INTERVAL 7 DAY)
ORDER BY v.FECHA_LIMITE_VENTA ASC;

-- Consulta 3 (RC-02): Merma en kilos y costo económico por producto y motivo
SELECT
    pr.ID_PRODUCTO,
    pr.NOMBRE_PRODUCTO,
    m.MOTIVO,
    SUM(m.KG_MERMA)                         AS TOTAL_MERMA_KG,
    ROUND(SUM(m.KG_MERMA * l.COSTO_KG), 2)  AS COSTO_PERDIDA_SOLES
FROM MERMA m
INNER JOIN LOTE l      ON m.LOTE_ID_LOTE = l.ID_LOTE
INNER JOIN PRODUCTO pr ON l.PRODUCTO_ID_PRODUCTO = pr.ID_PRODUCTO
GROUP BY pr.ID_PRODUCTO, pr.NOMBRE_PRODUCTO, m.MOTIVO
ORDER BY COSTO_PERDIDA_SOLES DESC;

-- Consulta 4 (RC-03): Rentabilidad por producto (ingresos, costo, utilidad bruta y margen %)
SELECT
    pr.ID_PRODUCTO,
    f.NOMBRE_FRUTA,
    pr.NOMBRE_PRODUCTO,
    SUM(d.CANTIDAD_KG)                                      AS KG_VENDIDOS,
    ROUND(SUM(d.CANTIDAD_KG * d.PRECIO_KG), 2)              AS INGRESOS_SOLES,
    ROUND(SUM(d.CANTIDAD_KG * l.COSTO_KG), 2)               AS COSTO_SOLES,
    ROUND(SUM(d.CANTIDAD_KG * (d.PRECIO_KG - l.COSTO_KG)), 2) AS UTILIDAD_BRUTA,
    ROUND(
        SUM(d.CANTIDAD_KG * (d.PRECIO_KG - l.COSTO_KG)) * 100.0
        / NULLIF(SUM(d.CANTIDAD_KG * d.PRECIO_KG), 0), 2
    ) AS MARGEN_PORC
FROM DETALLE_PEDIDO d
INNER JOIN PEDIDO p    ON d.PEDIDO_ID_PEDIDO = p.ID_PEDIDO
INNER JOIN LOTE l      ON d.LOTE_ID_LOTE = l.ID_LOTE
INNER JOIN PRODUCTO pr ON l.PRODUCTO_ID_PRODUCTO = pr.ID_PRODUCTO
INNER JOIN FRUTA f     ON pr.FRUTA_ID_FRUTA = f.ID_FRUTA
WHERE p.ESTADO_PEDIDO <> 'Anulado'
GROUP BY pr.ID_PRODUCTO, f.NOMBRE_FRUTA, pr.NOMBRE_PRODUCTO
ORDER BY UTILIDAD_BRUTA DESC;

-- Consulta 5 (RC-02): Desempeño de proveedores (LEFT JOIN a tabla derivada sin duplicar filas)
SELECT
    pv.ID_PROVEEDOR,
    pv.RAZON_SOCIAL,
    pv.ZONA_ORIGEN,
    COUNT(l.ID_LOTE)                            AS LOTES_SUMINISTRADOS,
    COALESCE(SUM(l.KG_INGRESADOS), 0.00)        AS TOTAL_KG_INGRESADOS,
    ROUND(AVG(l.COSTO_KG), 2)                   AS COSTO_PROMEDIO_KG,
    COALESCE(SUM(m.KG_MERMA_LOTE), 0.00)        AS TOTAL_MERMA_KG,
    ROUND(
        COALESCE(SUM(m.KG_MERMA_LOTE), 0) * 100.0
        / NULLIF(SUM(l.KG_INGRESADOS), 0), 2
    ) AS PORCENTAJE_MERMA
FROM PROVEEDOR pv
LEFT JOIN LOTE l ON pv.ID_PROVEEDOR = l.PROVEEDOR_ID_PROVEEDOR
LEFT JOIN (
    SELECT LOTE_ID_LOTE, SUM(KG_MERMA) AS KG_MERMA_LOTE
    FROM MERMA
    GROUP BY LOTE_ID_LOTE
) m ON l.ID_LOTE = m.LOTE_ID_LOTE
GROUP BY pv.ID_PROVEEDOR, pv.RAZON_SOCIAL, pv.ZONA_ORIGEN
ORDER BY PORCENTAJE_MERMA DESC;

-- Consulta 6 (RC-04): Clientes de mayor valor (compras acumuladas > S/ 3,000 con HAVING)
SELECT
    cl.ID_CLIENTE,
    cl.DNI_RUC,
    cl.NOMBRE_RAZON_SOCIAL,
    cl.TIPO_CLIENTE,
    COUNT(DISTINCT p.ID_PEDIDO)                AS CANT_PEDIDOS,
    SUM(d.CANTIDAD_KG)                         AS TOTAL_KG,
    ROUND(SUM(d.CANTIDAD_KG * d.PRECIO_KG), 2) AS TOTAL_COMPRAS_SOLES
FROM CLIENTE cl
INNER JOIN PEDIDO p         ON cl.ID_CLIENTE = p.CLIENTE_ID_CLIENTE
INNER JOIN DETALLE_PEDIDO d ON p.ID_PEDIDO = d.PEDIDO_ID_PEDIDO
WHERE p.ESTADO_PEDIDO <> 'Anulado'
GROUP BY cl.ID_CLIENTE, cl.DNI_RUC, cl.NOMBRE_RAZON_SOCIAL, cl.TIPO_CLIENTE
HAVING SUM(d.CANTIDAD_KG * d.PRECIO_KG) > 3000.00
ORDER BY TOTAL_COMPRAS_SOLES DESC;

-- Consulta 7 (RC-04): Ventas y comisión por vendedor (Especialización EMPLEADO -> VENDEDOR)
SELECT
    e.ID_EMPLEADO,
    CONCAT(e.NOMBRE, ' ', e.APELLIDO)                             AS VENDEDOR,
    v.COMISION_PORC,
    COUNT(DISTINCT p.ID_PEDIDO)                                   AS PEDIDOS_ATENDIDOS,
    SUM(d.CANTIDAD_KG)                                            AS TOTAL_KG_VENDIDOS,
    ROUND(SUM(d.CANTIDAD_KG * d.PRECIO_KG), 2)                    AS MONTO_VENDIDO_SOLES,
    ROUND(SUM(d.CANTIDAD_KG * d.PRECIO_KG) * (v.COMISION_PORC / 100), 2) AS COMISION_SOLES
FROM EMPLEADO e
INNER JOIN VENDEDOR v       ON e.ID_EMPLEADO = v.EMPLEADO_ID_EMPLEADO
INNER JOIN PEDIDO p         ON v.EMPLEADO_ID_EMPLEADO = p.VENDEDOR_ID_EMPLEADO
INNER JOIN DETALLE_PEDIDO d ON p.ID_PEDIDO = d.PEDIDO_ID_PEDIDO
WHERE p.ESTADO_PEDIDO <> 'Anulado'
GROUP BY e.ID_EMPLEADO, e.NOMBRE, e.APELLIDO, v.COMISION_PORC
ORDER BY MONTO_VENDIDO_SOLES DESC;

-- Consulta 8 (RC-05): Cuentas por cobrar vencidas (INNER JOIN + LEFT JOIN PAGO + HAVING)
SELECT
    c.ID_COMPROBANTE,
    CONCAT(c.SERIE, '-', c.CORRELATIVO)                              AS NRO_COMPROBANTE,
    cl.NOMBRE_RAZON_SOCIAL                                           AS CLIENTE,
    p.FECHA_ENTREGA,
    p.DIAS_CREDITO,
    DATE_ADD(p.FECHA_ENTREGA, INTERVAL p.DIAS_CREDITO DAY)           AS FECHA_VENCIMIENTO,
    DATEDIFF(CURDATE(), DATE_ADD(p.FECHA_ENTREGA, INTERVAL p.DIAS_CREDITO DAY)) AS DIAS_VENCIDOS,
    c.TOTAL_FINAL,
    COALESCE(SUM(pg.MONTO), 0.00)                                    AS MONTO_PAGADO,
    (c.TOTAL_FINAL - COALESCE(SUM(pg.MONTO), 0.00))                  AS SALDO_PENDIENTE
FROM COMPROBANTE c
INNER JOIN PEDIDO p   ON c.PEDIDO_ID_PEDIDO = p.ID_PEDIDO
INNER JOIN CLIENTE cl ON p.CLIENTE_ID_CLIENTE = cl.ID_CLIENTE
LEFT JOIN PAGO pg     ON c.ID_COMPROBANTE = pg.COMPROBANTE_ID_COMPROBANTE
WHERE p.DIAS_CREDITO > 0
  AND p.ESTADO_PEDIDO <> 'Anulado'
GROUP BY
    c.ID_COMPROBANTE, c.SERIE, c.CORRELATIVO, cl.NOMBRE_RAZON_SOCIAL,
    p.FECHA_ENTREGA, p.DIAS_CREDITO, c.TOTAL_FINAL
HAVING
    (c.TOTAL_FINAL - COALESCE(SUM(pg.MONTO), 0.00)) > 0
    AND DATE_ADD(p.FECHA_ENTREGA, INTERVAL p.DIAS_CREDITO DAY) < CURDATE()
ORDER BY FECHA_VENCIMIENTO ASC;

-- Consulta 9 (RC-06): Productos del catálogo sin ventas registradas (Subconsulta correlacionada NOT EXISTS)
SELECT
    pr.ID_PRODUCTO,
    f.NOMBRE_FRUTA,
    pr.NOMBRE_PRODUCTO,
    pr.VARIEDAD,
    pr.CALIBRE,
    pr.PRECIO_BASE_KG
FROM PRODUCTO pr
INNER JOIN FRUTA f ON pr.FRUTA_ID_FRUTA = f.ID_FRUTA
WHERE NOT EXISTS (
    SELECT 1
    FROM LOTE l
    INNER JOIN DETALLE_PEDIDO d ON l.ID_LOTE = d.LOTE_ID_LOTE
    INNER JOIN PEDIDO p         ON d.PEDIDO_ID_PEDIDO = p.ID_PEDIDO
    WHERE l.PRODUCTO_ID_PRODUCTO = pr.ID_PRODUCTO
      AND p.ESTADO_PEDIDO <> 'Anulado'
);

-- Consulta 10 (RC-04): Clientes con ticket promedio por pedido superior al promedio general (Subconsulta escalar en HAVING)
SELECT
    t.ID_CLIENTE,
    t.DNI_RUC,
    t.NOMBRE_RAZON_SOCIAL,
    COUNT(t.ID_PEDIDO)               AS CANT_PEDIDOS,
    ROUND(AVG(t.TOTAL_PEDIDO), 2)    AS TICKET_PROMEDIO_SOLES
FROM (
    SELECT
        cl.ID_CLIENTE,
        cl.DNI_RUC,
        cl.NOMBRE_RAZON_SOCIAL,
        p.ID_PEDIDO,
        SUM(d.CANTIDAD_KG * d.PRECIO_KG) AS TOTAL_PEDIDO
    FROM CLIENTE cl
    INNER JOIN PEDIDO p         ON cl.ID_CLIENTE = p.CLIENTE_ID_CLIENTE
    INNER JOIN DETALLE_PEDIDO d ON p.ID_PEDIDO = d.PEDIDO_ID_PEDIDO
    WHERE p.ESTADO_PEDIDO <> 'Anulado'
    GROUP BY cl.ID_CLIENTE, cl.DNI_RUC, cl.NOMBRE_RAZON_SOCIAL, p.ID_PEDIDO
) t
GROUP BY t.ID_CLIENTE, t.DNI_RUC, t.NOMBRE_RAZON_SOCIAL
HAVING AVG(t.TOTAL_PEDIDO) > (
    SELECT AVG(g.TOTAL_PEDIDO)
    FROM (
        SELECT p2.ID_PEDIDO, SUM(d2.CANTIDAD_KG * d2.PRECIO_KG) AS TOTAL_PEDIDO
        FROM PEDIDO p2
        INNER JOIN DETALLE_PEDIDO d2 ON p2.ID_PEDIDO = d2.PEDIDO_ID_PEDIDO
        WHERE p2.ESTADO_PEDIDO <> 'Anulado'
        GROUP BY p2.ID_PEDIDO
    ) g
)
ORDER BY TICKET_PROMEDIO_SOLES DESC;

-- Consulta 11 (RC-03): Evolución mensual de kilos y ventas por fruta
SELECT
    DATE_FORMAT(p.FECHA_PEDIDO, '%Y-%m')        AS MES,
    f.NOMBRE_FRUTA,
    COUNT(DISTINCT p.ID_PEDIDO)                 AS CANT_PEDIDOS,
    SUM(d.CANTIDAD_KG)                          AS TOTAL_KG,
    ROUND(SUM(d.CANTIDAD_KG * d.PRECIO_KG), 2)  AS VENTAS_SOLES
FROM PEDIDO p
INNER JOIN DETALLE_PEDIDO d ON p.ID_PEDIDO = d.PEDIDO_ID_PEDIDO
INNER JOIN LOTE l           ON d.LOTE_ID_LOTE = l.ID_LOTE
INNER JOIN PRODUCTO pr      ON l.PRODUCTO_ID_PRODUCTO = pr.ID_PRODUCTO
INNER JOIN FRUTA f          ON pr.FRUTA_ID_FRUTA = f.ID_FRUTA
WHERE p.ESTADO_PEDIDO <> 'Anulado'
GROUP BY DATE_FORMAT(p.FECHA_PEDIDO, '%Y-%m'), f.NOMBRE_FRUTA
ORDER BY MES ASC, VENTAS_SOLES DESC;

-- Consulta 12 (RC-05): Pedidos atrasados (no entregados cuya fecha de entrega ya venció)
SELECT
    p.ID_PEDIDO,
    cl.NOMBRE_RAZON_SOCIAL                  AS CLIENTE,
    cl.DISTRITO,
    p.FECHA_PEDIDO,
    p.FECHA_ENTREGA,
    DATEDIFF(CURDATE(), p.FECHA_ENTREGA)    AS DIAS_ATRASO,
    p.ESTADO_PEDIDO,
    CONCAT(ec.NOMBRE, ' ', ec.APELLIDO)     AS CHOFER_ASIGNADO
FROM PEDIDO p
INNER JOIN CLIENTE cl ON p.CLIENTE_ID_CLIENTE = cl.ID_CLIENTE
LEFT JOIN EMPLEADO ec ON p.CHOFER_ID_EMPLEADO = ec.ID_EMPLEADO
WHERE p.ESTADO_PEDIDO NOT IN ('Entregado', 'Anulado')
  AND p.FECHA_ENTREGA < CURDATE()
ORDER BY DIAS_ATRASO DESC;

-- Consulta 13 (RC-06): Carga de trabajo por chofer (repartos y kilos transportados)
SELECT
    e.ID_EMPLEADO,
    CONCAT(e.NOMBRE, ' ', e.APELLIDO) AS CHOFER,
    ch.PLACA,
    COUNT(DISTINCT p.ID_PEDIDO)       AS TOTAL_REPARTOS,
    SUM(d.CANTIDAD_KG)                AS TOTAL_KG_TRANSPORTADOS
FROM EMPLEADO e
INNER JOIN CHOFER ch        ON e.ID_EMPLEADO = ch.EMPLEADO_ID_EMPLEADO
INNER JOIN PEDIDO p         ON ch.EMPLEADO_ID_EMPLEADO = p.CHOFER_ID_EMPLEADO
INNER JOIN DETALLE_PEDIDO d ON p.ID_PEDIDO = d.PEDIDO_ID_PEDIDO
WHERE p.ESTADO_PEDIDO <> 'Anulado'
GROUP BY e.ID_EMPLEADO, e.NOMBRE, e.APELLIDO, ch.PLACA
ORDER BY TOTAL_REPARTOS DESC, TOTAL_KG_TRANSPORTADOS DESC;

-- Consulta 14 (RC-05): Auditoría de descuentos (ventas por debajo del precio base)
SELECT
    p.ID_PEDIDO,
    p.FECHA_PEDIDO,
    CONCAT(ev.NOMBRE, ' ', ev.APELLIDO)                                 AS VENDEDOR,
    pr.NOMBRE_PRODUCTO,
    d.CANTIDAD_KG,
    pr.PRECIO_BASE_KG,
    d.PRECIO_KG                                                         AS PRECIO_PACTADO,
    ROUND(((pr.PRECIO_BASE_KG - d.PRECIO_KG) / pr.PRECIO_BASE_KG) * 100, 2) AS DESCUENTO_PORC
FROM DETALLE_PEDIDO d
INNER JOIN PEDIDO p    ON d.PEDIDO_ID_PEDIDO = p.ID_PEDIDO
INNER JOIN EMPLEADO ev ON p.VENDEDOR_ID_EMPLEADO = ev.ID_EMPLEADO
INNER JOIN LOTE l      ON d.LOTE_ID_LOTE = l.ID_LOTE
INNER JOIN PRODUCTO pr ON l.PRODUCTO_ID_PRODUCTO = pr.ID_PRODUCTO
WHERE p.ESTADO_PEDIDO <> 'Anulado'
  AND d.PRECIO_KG < pr.PRECIO_BASE_KG
ORDER BY DESCUENTO_PORC DESC;

-- Consulta 15 (RC-06): Comprobante digital completo de un pedido (JOIN de 6 tablas, ej. Pedido #4)
SELECT
    CONCAT(c.SERIE, '-', c.CORRELATIVO)        AS NRO_COMPROBANTE,
    c.TIPO_COMPROBANTE,
    c.FECHA_EMISION,
    cl.DNI_RUC,
    cl.NOMBRE_RAZON_SOCIAL                     AS CLIENTE,
    l.CODIGO_LOTE,
    pr.NOMBRE_PRODUCTO,
    pr.AFECTACION_IGV,
    d.CANTIDAD_KG,
    d.PRECIO_KG,
    ROUND(d.CANTIDAD_KG * d.PRECIO_KG, 2)      AS SUBTOTAL_ITEM,
    c.OP_EXONERADA,
    c.OP_GRAVADA,
    c.IGV,
    c.TOTAL_FINAL
FROM COMPROBANTE c
INNER JOIN PEDIDO p         ON c.PEDIDO_ID_PEDIDO = p.ID_PEDIDO
INNER JOIN CLIENTE cl       ON p.CLIENTE_ID_CLIENTE = cl.ID_CLIENTE
INNER JOIN DETALLE_PEDIDO d ON p.ID_PEDIDO = d.PEDIDO_ID_PEDIDO
INNER JOIN LOTE l           ON d.LOTE_ID_LOTE = l.ID_LOTE
INNER JOIN PRODUCTO pr      ON l.PRODUCTO_ID_PRODUCTO = pr.ID_PRODUCTO
WHERE p.ID_PEDIDO = 4;

-- Verificación rápida de las 3 vistas (capturas para [1.6])
SELECT * FROM V_STOCK_LOTES;
SELECT * FROM V_CHOFERES_REPARTO;
SELECT * FROM V_RESUMEN_VENTAS_CONSULTOR;


-- ============================================================================
-- SECCIÓN 6: DCL - CONTROL DE ACCESO (PRINCIPIO DE MÍNIMO PRIVILEGIO)
-- ============================================================================

DROP USER IF EXISTS
    'admin_galavery'@'localhost',
    'vend_galavery'@'localhost',
    'alm_galavery'@'localhost',
    'cons_galavery'@'localhost';

DROP ROLE IF EXISTS
    'rol_administrador',
    'rol_vendedor',
    'rol_almacenero',
    'rol_consultor';

CREATE ROLE 'rol_administrador', 'rol_vendedor', 'rol_almacenero', 'rol_consultor';

-- 6.1 Administrador (DBA): control total sobre el esquema
GRANT ALL PRIVILEGES ON galavery_db.* TO 'rol_administrador';

-- 6.2 Vendedor (Operador de ventas): gestiona clientes, pedidos, comprobantes y pagos;
--     no elimina pedidos ni accede a costos de lotes, proveedores ni datos del personal.
GRANT SELECT, INSERT, UPDATE, DELETE ON galavery_db.PEDIDO             TO 'rol_vendedor';
GRANT SELECT, INSERT, UPDATE         ON galavery_db.DETALLE_PEDIDO     TO 'rol_vendedor';
GRANT SELECT, INSERT, UPDATE         ON galavery_db.CLIENTE            TO 'rol_vendedor';
GRANT SELECT, INSERT                 ON galavery_db.COMPROBANTE        TO 'rol_vendedor';
GRANT SELECT, INSERT                 ON galavery_db.PAGO               TO 'rol_vendedor';
GRANT SELECT                         ON galavery_db.PRODUCTO           TO 'rol_vendedor';
GRANT SELECT                         ON galavery_db.FRUTA              TO 'rol_vendedor';
GRANT SELECT                         ON galavery_db.V_STOCK_LOTES      TO 'rol_vendedor';
GRANT SELECT                         ON galavery_db.V_CHOFERES_REPARTO TO 'rol_vendedor';
-- Los pedidos no se borran físicamente; se anulan por estado para trazabilidad:
REVOKE DELETE ON galavery_db.PEDIDO FROM 'rol_vendedor';

-- 6.3 Almacenero (Operador de almacén): registra lotes y mermas;
--     no elimina lotes ni accede a clientes, ventas ni cobranzas.
GRANT SELECT, INSERT, UPDATE, DELETE ON galavery_db.LOTE          TO 'rol_almacenero';
GRANT SELECT, INSERT                 ON galavery_db.MERMA         TO 'rol_almacenero';
GRANT SELECT                         ON galavery_db.PRODUCTO      TO 'rol_almacenero';
GRANT SELECT                         ON galavery_db.FRUTA         TO 'rol_almacenero';
GRANT SELECT                         ON galavery_db.PROVEEDOR     TO 'rol_almacenero';
GRANT SELECT                         ON galavery_db.V_STOCK_LOTES TO 'rol_almacenero';
-- Los lotes no se borran físicamente para preservar trazabilidad sanitaria y de costos:
REVOKE DELETE ON galavery_db.LOTE FROM 'rol_almacenero';

-- 6.4 Consultor (Contador / Gerencia): solo lectura sobre vista agregada (sin datos personales)
GRANT SELECT ON galavery_db.V_RESUMEN_VENTAS_CONSULTOR TO 'rol_consultor';

-- 6.5 Creación de usuarios locales y asignación de roles por defecto
CREATE USER 'admin_galavery'@'localhost' IDENTIFIED BY 'Cambiar#Admin2026';
CREATE USER 'vend_galavery'@'localhost'  IDENTIFIED BY 'Cambiar#Vend2026';
CREATE USER 'alm_galavery'@'localhost'   IDENTIFIED BY 'Cambiar#Alm2026';
CREATE USER 'cons_galavery'@'localhost'  IDENTIFIED BY 'Cambiar#Cons2026';

GRANT 'rol_administrador' TO 'admin_galavery'@'localhost';
GRANT 'rol_vendedor'      TO 'vend_galavery'@'localhost';
GRANT 'rol_almacenero'    TO 'alm_galavery'@'localhost';
GRANT 'rol_consultor'     TO 'cons_galavery'@'localhost';

SET DEFAULT ROLE ALL TO
    'admin_galavery'@'localhost',
    'vend_galavery'@'localhost',
    'alm_galavery'@'localhost',
    'cons_galavery'@'localhost';

-- 6.6 Verificación de privilegios (evidencia para [1.7] y CE-05)
SHOW GRANTS FOR 'admin_galavery'@'localhost' USING 'rol_administrador';
SHOW GRANTS FOR 'vend_galavery'@'localhost'  USING 'rol_vendedor';
SHOW GRANTS FOR 'alm_galavery'@'localhost'   USING 'rol_almacenero';
SHOW GRANTS FOR 'cons_galavery'@'localhost'  USING 'rol_consultor';

-- ============================================================================
-- FIN DEL SCRIPT
-- Verificación posterior recomendada:
--   SELECT COUNT(*) FROM information_schema.tables
--   WHERE table_schema='galavery_db' AND table_type='BASE TABLE'; -- esperado: 14
--   SHOW FULL TABLES IN galavery_db WHERE Table_type='VIEW';       -- esperado: 3 vistas
-- Las pruebas T1-T6 deben ejecutarse individualmente y se espera el error indicado
-- en cada comentario; no ejecutar todas juntas en el flujo principal.
-- ============================================================================
