-- ============================================================
-- PARTE 2: Restaurar VentasDB en MIRROR con NORECOVERY
-- Ejecutar en: MIRROR
-- ============================================================

USE master;
GO

-- Si ya existe una restauracion previa, quitarla
IF EXISTS (SELECT name FROM sys.databases WHERE name = 'VentasDB')
BEGIN
    -- Solo se puede eliminar si NO esta en RESTORING (primer intento)
    -- Si esta en RESTORING se sobreescribe con la restauracion
    PRINT '>>> VentasDB ya existe, se sobreescribira con REPLACE';
END
GO

-- Restaurar backup completo con NORECOVERY
-- (la BD queda en modo RESTORING, lista para mirroring)
RESTORE DATABASE VentasDB
    FROM DISK = '/backup/VentasDB_full.bak'
    WITH NORECOVERY,
         REPLACE,
         MOVE 'VentasDB'     TO '/var/opt/mssql/data/VentasDB.mdf',
         MOVE 'VentasDB_log' TO '/var/opt/mssql/data/VentasDB_log.ldf',
         STATS = 10;
GO

-- Aplicar el log de transacciones con NORECOVERY
RESTORE LOG VentasDB
    FROM DISK = '/backup/VentasDB_log.bak'
    WITH NORECOVERY,
         STATS = 10;
GO

PRINT '>>> VentasDB restaurada en MIRROR con NORECOVERY (modo RESTORING).';
GO

SELECT name, state_desc, recovery_model_desc
FROM sys.databases
WHERE name = 'VentasDB';
GO
