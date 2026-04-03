-- ============================================================
-- PARTE 3: Verificar sincronizacion y estado del mirroring
-- Ejecutar en: PRINCIPAL
-- ============================================================

USE master;
GO

-- Estado del mirroring
SELECT
    DB_NAME(database_id)           AS BaseDatos,
    mirroring_state_desc           AS Estado,
    mirroring_role_desc            AS Rol,
    mirroring_safety_level_desc    AS Modo,
    mirroring_partner_name         AS Servidor_Partner,
    mirroring_witness_name         AS Testigo,
    mirroring_witness_state_desc   AS Estado_Testigo
FROM sys.database_mirroring
WHERE mirroring_state IS NOT NULL;
GO

-- Datos actuales en el PRINCIPAL
USE VentasDB;
GO

SELECT 'Clientes' AS Tabla, COUNT(*) AS Registros FROM Clientes
UNION ALL
SELECT 'Productos', COUNT(*) FROM Productos
UNION ALL
SELECT 'Ventas',    COUNT(*) FROM Ventas;
GO

SELECT * FROM Clientes ORDER BY id;
GO
