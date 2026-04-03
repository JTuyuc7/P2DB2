-- ============================================================
-- PARTE 3: Verificar estado despues del failover
-- Ejecutar en: MIRROR (despues de docker stop sql-principal
--              y de ejecutar FORCE_SERVICE_ALLOW_DATA_LOSS)
-- ============================================================

USE master;
GO

-- Estado del mirroring en el servidor activo
SELECT
    DB_NAME(database_id)           AS BaseDatos,
    mirroring_state_desc           AS Estado,
    mirroring_role_desc            AS Rol_Actual,
    mirroring_safety_level_desc    AS Modo,
    mirroring_partner_name         AS Partner
FROM sys.database_mirroring
WHERE mirroring_state IS NOT NULL;
GO

-- Verificar que los datos estan disponibles (incluyendo los insertados en la Prueba 2)
USE VentasDB;
GO

SELECT * FROM Clientes ORDER BY id;
GO

SELECT 'Clientes' AS Tabla, COUNT(*) AS Total FROM Clientes
UNION ALL
SELECT 'Productos', COUNT(*) FROM Productos
UNION ALL
SELECT 'Ventas',    COUNT(*) FROM Ventas;
GO
