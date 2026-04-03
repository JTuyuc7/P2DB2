-- ============================================================
-- PARTE 1: Preparacion - Crear BD, tabla e insertar datos
-- Ejecutar en: PRINCIPAL
-- ============================================================

USE master;
GO

-- Configurar modelo de recuperacion FULL (requerido para mirroring)
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'VentasDB')
BEGIN
    CREATE DATABASE VentasDB;
END
GO

ALTER DATABASE VentasDB SET RECOVERY FULL;
GO

USE VentasDB;
GO

-- Tabla principal del proyecto
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Clientes')
BEGIN
    CREATE TABLE Clientes (
        id     INT          PRIMARY KEY,
        nombre VARCHAR(100) NOT NULL,
        ciudad VARCHAR(100) NOT NULL
    );
END
GO

-- Tabla adicional para pruebas de sincronizacion
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Productos')
BEGIN
    CREATE TABLE Productos (
        id          INT           PRIMARY KEY IDENTITY(1,1),
        nombre      VARCHAR(100)  NOT NULL,
        precio      DECIMAL(10,2) NOT NULL,
        stock       INT           NOT NULL DEFAULT 0,
        created_at  DATETIME      NOT NULL DEFAULT GETDATE()
    );
END
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Ventas')
BEGIN
    CREATE TABLE Ventas (
        id           INT           PRIMARY KEY IDENTITY(1,1),
        cliente_id   INT           NOT NULL REFERENCES Clientes(id),
        producto_id  INT           NOT NULL REFERENCES Productos(id),
        cantidad     INT           NOT NULL,
        total        DECIMAL(10,2) NOT NULL,
        fecha        DATETIME      NOT NULL DEFAULT GETDATE()
    );
END
GO

-- ============================================================
-- Datos de prueba: Clientes
-- ============================================================
DELETE FROM Ventas;
DELETE FROM Productos;
DELETE FROM Clientes;
GO

INSERT INTO Clientes (id, nombre, ciudad) VALUES
(1,  'Juan Perez',        'Guatemala'),
(2,  'Maria Lopez',       'Quetzaltenango'),
(3,  'Carlos Gomez',      'Escuintla'),
(4,  'Ana Martinez',      'Antigua Guatemala'),
(5,  'Luis Hernandez',    'Cobán'),
(6,  'Sofia Ramirez',     'Huehuetenango'),
(7,  'Diego Torres',      'Retalhuleu'),
(8,  'Valeria Castillo',  'Mazatenango'),
(9,  'Andres Morales',    'Puerto Barrios'),
(10, 'Gabriela Fuentes',  'Flores');
GO

-- Datos de prueba: Productos
INSERT INTO Productos (nombre, precio, stock) VALUES
('Laptop HP 15',        5500.00, 10),
('Monitor Samsung 24"', 1800.00, 25),
('Teclado Logitech',     350.00, 50),
('Mouse Inalambrico',    180.00, 75),
('Disco SSD 500GB',      650.00, 30);
GO

-- Datos de prueba: Ventas
INSERT INTO Ventas (cliente_id, producto_id, cantidad, total) VALUES
(1, 1, 1, 5500.00),
(2, 3, 2,  700.00),
(3, 4, 1,  180.00),
(4, 2, 1, 1800.00),
(5, 5, 2, 1300.00);
GO

PRINT '>>> Base de datos VentasDB creada con datos de prueba.';
GO

SELECT 'Clientes' AS Tabla, COUNT(*) AS Registros FROM Clientes
UNION ALL
SELECT 'Productos', COUNT(*) FROM Productos
UNION ALL
SELECT 'Ventas',    COUNT(*) FROM Ventas;
GO
