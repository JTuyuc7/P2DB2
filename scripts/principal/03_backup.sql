-- ============================================================
-- PARTE 2: Backup completo + log para restaurar en MIRROR
-- Ejecutar en: PRINCIPAL
-- ============================================================

USE master;
GO

-- Backup completo (WITH FORMAT crea un nuevo media set)
BACKUP DATABASE VentasDB
    TO DISK = '/backup/VentasDB_full.bak'
    WITH FORMAT, INIT,
         NAME = 'VentasDB-Full-Backup',
         STATS = 10;
GO

-- Backup de log de transacciones (indispensable para mirroring)
BACKUP LOG VentasDB
    TO DISK = '/backup/VentasDB_log.bak'
    WITH FORMAT, INIT,
         NAME = 'VentasDB-Log-Backup',
         STATS = 10;
GO

PRINT '>>> Backups creados en /backup/VentasDB_full.bak y /backup/VentasDB_log.bak';
GO
