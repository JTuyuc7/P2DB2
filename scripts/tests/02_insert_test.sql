-- ============================================================
-- PARTE 3: Insertar registros en PRINCIPAL y verificar en MIRROR
-- Ejecutar en: PRINCIPAL
-- ============================================================

USE VentasDB;
GO

-- Insertar nuevos clientes para verificar sincronizacion en tiempo real
INSERT INTO Clientes (id, nombre, ciudad) VALUES
(11, 'Roberto Juarez',   'Chiquimula'),
(12, 'Elena Sandoval',   'Jalapa'),
(13, 'Marco Pineda',     'Zacapa');
GO

-- Insertar venta nueva
INSERT INTO Ventas (cliente_id, producto_id, cantidad, total)
VALUES (11, 1, 2, 11000.00);
GO

PRINT '>>> Registros insertados en PRINCIPAL.';
GO

-- Verificar conteo de registros
SELECT 'Clientes' AS Tabla, COUNT(*) AS Total FROM Clientes
UNION ALL
SELECT 'Ventas', COUNT(*) FROM Ventas;
GO
