-- ============================================================
-- PARTE 2: Iniciar mirroring
-- IMPORTANTE: ejecutar MIRROR primero, luego PRINCIPAL
-- ============================================================

-- *** PASO A: Ejecutar en MIRROR ***
-- (Descomentar y ejecutar en el servidor MIRROR)
/*
USE master;
GO
ALTER DATABASE VentasDB
    SET PARTNER = 'TCP://sql-principal:5022';
GO
PRINT '>>> MIRROR: partner configurado apuntando a PRINCIPAL';
*/

-- *** PASO B: Ejecutar en PRINCIPAL ***
-- (Descomentar y ejecutar en el servidor PRINCIPAL)
/*
USE master;
GO
ALTER DATABASE VentasDB
    SET PARTNER = 'TCP://sql-mirror:5022';
GO
PRINT '>>> PRINCIPAL: mirroring iniciado con MIRROR';
*/

-- *** OPCIONAL: Configurar modo High Safety (con transacciones sincronas) ***
-- Por defecto es High Performance (asincrono). Para High Safety:
/*
-- Ejecutar en PRINCIPAL:
ALTER DATABASE VentasDB SET SAFETY FULL;   -- High Safety (sin testigo = manual failover)
-- ALTER DATABASE VentasDB SET SAFETY OFF;  -- High Performance (asincrono)
*/

-- Verificar estado del mirroring (ejecutar en PRINCIPAL)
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
